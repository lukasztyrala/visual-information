# 002 · Fetch the data that isn't in sources/
#   1. OpenStreetMap base map for Kraków -> data/basemap.gpkg
#      City boundary, streets, bike routes, rivers, water, railways, plus
#      approximate locations for counters missing from the ZTP GeoJSON.
#      Downloads the Geofabrik Małopolskie extract once (~185 MB, git-ignored).
#   2. IMGW-PIB weather for Kraków-Balice -> data/weather_imgw.csv
#      Daily temperature and precipitation, and daily mean wind from the hourly
#      observations, 2016–2026. Raw zips are cached in data/imgw/ (git-ignored).
# Each step is skipped when its output exists; delete the output to rebuild it.
# Run from the repository root:  Rscript projects/002-biking-in-krakow/get-data.R
# Map data © OpenStreetMap contributors (ODbL). Weather: IMGW-PIB public data.

library(sf)
library(dplyr)
library(readr)
library(osmextract)

project  <- "002-biking-in-krakow"
data_dir <- here::here("projects", project, "data")

crs_pl <- 2180  # PUWG 1992, metres

# ---- 1. OpenStreetMap base map ------------------------------------------------

build_basemap <- function(out) {
  osm_dir <- file.path(data_dir, "osm")
  dir.create(osm_dir, recursive = TRUE, showWarnings = FALSE)

  pbf <- oe_download(
    file_url = oe_match("malopolskie", provider = "geofabrik", quiet = TRUE)$url,
    provider = "geofabrik", download_directory = osm_dir, quiet = TRUE
  )

  # City boundary
  admin <- oe_read(
    pbf, layer = "multipolygons", quiet = TRUE,
    download_directory = osm_dir,
    query = "SELECT * FROM multipolygons
             WHERE boundary = 'administrative' AND name = 'Kraków'"
  )
  boundary <- admin |>
    filter(admin_level %in% c("6", "7")) |>
    arrange(admin_level) |>
    slice(1) |>
    select(name, admin_level) |>
    st_transform(crs_pl) |>
    st_make_valid()

  bbox_4326 <- st_as_sfc(st_bbox(st_transform(st_buffer(boundary, 500), 4326)))

  # Lines and polygons inside the city bbox
  line_tags <- c("bicycle", "cycleway", "cycleway:left", "cycleway:right",
                 "cycleway:both", "service", "usage")
  lines_gpkg <- oe_vectortranslate(
    pbf, layer = "lines", extra_tags = line_tags,
    boundary = bbox_4326, boundary_type = "spat", quiet = TRUE
  )
  lines <- st_read(lines_gpkg, layer = "lines", quiet = TRUE) |> st_transform(crs_pl)

  polys_gpkg <- oe_vectortranslate(
    pbf, layer = "multipolygons", extra_tags = c("water"),
    boundary = bbox_4326, boundary_type = "spat", quiet = TRUE
  )
  polys <- st_read(polys_gpkg, layer = "multipolygons", quiet = TRUE) |> st_transform(crs_pl)

  # Clip to the city and keep only the input's own geometry type (clipping can
  # leave stray points where lines touch the boundary).
  clip <- function(x) {
    type <- if (any(grepl("POLYGON", st_geometry_type(x)))) "POLYGON" else "LINESTRING"
    x |>
      st_make_valid() |>
      st_intersection(st_geometry(boundary)) |>
      st_collection_extract(type) |>
      st_simplify(dTolerance = 2, preserveTopology = TRUE)
  }

  major <- c("motorway", "trunk", "primary", "secondary", "tertiary",
             "motorway_link", "trunk_link", "primary_link", "secondary_link", "tertiary_link")
  minor <- c("unclassified", "residential", "living_street")

  streets <- lines |>
    filter(highway %in% c(major, minor)) |>
    transmute(name, class = if_else(highway %in% major, "major", "minor")) |>
    clip()

  bike_lane <- c("lane", "track", "opposite_lane", "opposite_track")
  cycleways <- lines |>
    filter(
      highway == "cycleway" |
        (highway %in% c("path", "footway") & bicycle == "designated") |
        cycleway %in% bike_lane | cycleway_left %in% bike_lane |
        cycleway_right %in% bike_lane | cycleway_both %in% bike_lane
    ) |>
    transmute(name, highway) |>
    clip()

  rivers <- lines |>
    filter(waterway %in% c("river", "canal")) |>
    transmute(name, waterway) |>
    clip()

  water <- polys |>
    filter(natural == "water" | landuse == "reservoir") |>
    transmute(name, water) |>
    st_make_valid() |>
    filter(as.numeric(st_area(geometry)) > 5000) |>
    clip()

  rail <- lines |>
    filter(railway == "rail", is.na(service)) |>
    transmute(name, usage) |>
    clip()

  # Approximate locations for counters missing from the ZTP GeoJSON: middle of
  # the street's bike route in OSM, or of the street if it has none.
  approx_counter <- function(street) {
    on_street <- lines |> filter(grepl(street, name, fixed = TRUE), !is.na(highway))
    bike <- on_street |> filter(highway %in% c("cycleway", "path", "footway"))
    pick <- if (nrow(bike)) bike else on_street |> filter(highway %in% c(major, minor))
    if (!nrow(pick)) stop("No OSM street found for ", street)
    merged <- st_line_merge(st_union(st_geometry(pick)))
    parts <- st_cast(merged, "LINESTRING")
    longest <- parts[which.max(st_length(parts))]
    st_sf(counter = street, source = if (nrow(bike)) "OSM bike path" else "OSM street",
          geometry = st_line_sample(longest, sample = 0.5) |> st_cast("POINT"))
  }
  approx <- bind_rows(lapply(c("Brożka", "Nawojki", "Jancarza"), approx_counter))

  layers <- list(boundary = boundary, streets = streets, cycleways = cycleways,
                 rivers = rivers, water = water, rail = rail,
                 counters_approx = approx)
  for (nm in names(layers)) st_write(layers[[nm]], out, layer = nm, quiet = TRUE)

  # The converted GeoPackage is ~1 GB and only an intermediate step; the .pbf
  # stays so that a rebuild skips the download.
  unlink(unique(c(lines_gpkg, polys_gpkg)))

  message("Saved ", out, " (", round(file.size(out) / 1e6, 1), " MB)")
  print(sapply(layers, nrow))
}

basemap_out <- file.path(data_dir, "basemap.gpkg")
if (!file.exists(basemap_out)) build_basemap(basemap_out)

# ---- 2. IMGW-PIB weather, Kraków-Balice ----------------------------------------
# Synoptic station 350190566. Complete years come as one zip per station;
# the current year as one zip per month with every station. Files are CSV
# without a header, in Windows-1250. Status "8" = not measured (NA), "9" = no
# phenomenon (0, e.g. no precipitation). Hourly times are UTC.

imgw_url <- "https://danepubliczne.imgw.pl/data/dane_pomiarowo_obserwacyjne/dane_meteorologiczne"
station  <- "350190566"
years    <- 2016:2025
months   <- sprintf("2026_%02d", 1:11)

get_imgw <- function(out) {
  imgw_dir <- file.path(data_dir, "imgw")
  dir.create(imgw_dir, recursive = TRUE, showWarnings = FALSE)

  fetch <- function(kind, name) {
    folder <- sub("_.*", "", name)
    dest <- file.path(imgw_dir, paste0(kind, "_", name, ".zip"))
    if (!file.exists(dest)) {
      url <- sprintf("%s/%s/synop/%s/%s.zip", imgw_url, kind, folder, name)
      download.file(url, dest, mode = "wb", quiet = TRUE)
    }
    dest
  }

  read_zip <- function(zip, pattern) {
    files <- unzip(zip, list = TRUE)$Name
    files <- files[grepl(pattern, files)]
    bind_rows(lapply(files, function(f) {
      read_csv(unz(zip, f), col_names = FALSE, col_types = cols(.default = "c"),
               locale = locale(encoding = "windows-1250"), progress = FALSE)
    }))
  }

  value <- function(x, status) {
    x <- as.numeric(x)
    case_when(status %in% "8" ~ NA_real_, status %in% "9" ~ 0, TRUE ~ x)
  }

  # Daily: temperature and precipitation (file s_d_*)
  daily_zips <- c(vapply(years, \(y) fetch("dobowe", paste0(y, "_566_s")), ""),
                  vapply(months, \(m) fetch("dobowe", paste0(m, "_s")), ""))
  daily <- bind_rows(lapply(daily_zips, read_zip, pattern = "^s_d_[0-9]")) |>
    filter(X1 == station) |>
    transmute(
      date      = as.Date(sprintf("%s-%s-%s", X3, X4, X5)),
      tmax      = value(X6, X7),
      tmin      = value(X8, X9),
      tmean     = value(X10, X11),
      tground   = value(X12, X13),
      precip_mm = value(X14, X15)
    )

  # Hourly: wind speed (FWR, column 26) and gusts (PORW, column 28), file s_t_*
  hourly_zips <- c(vapply(years, \(y) fetch("terminowe", paste0(y, "_566_s")), ""),
                   vapply(months, \(m) fetch("terminowe", paste0(m, "_s")), ""))
  wind <- bind_rows(lapply(hourly_zips, read_zip, pattern = "^s_t_")) |>
    filter(X1 == station) |>
    transmute(
      date = as.Date(sprintf("%s-%s-%s", X3, X4, X5)),
      wind = value(X26, X27),
      gust = value(X28, X29)
    ) |>
    group_by(date) |>
    summarise(
      wind_hours   = sum(!is.na(wind)),
      wind_mean    = if (wind_hours >= 18) round(mean(wind, na.rm = TRUE), 2) else NA_real_,
      gust_max     = if (all(is.na(gust))) NA_real_ else max(gust, na.rm = TRUE),
      .groups = "drop"
    )

  weather <- full_join(daily, wind, by = "date") |>
    filter(date >= as.Date("2016-11-18"), date <= as.Date("2026-11-30")) |>
    arrange(date)

  write_csv(weather, out)
  message("Saved ", out, ": ", nrow(weather), " days, ",
          sum(is.na(weather$wind_mean)), " without daily mean wind")
}

weather_out <- file.path(data_dir, "weather_imgw.csv")
if (!file.exists(weather_out)) get_imgw(weather_out)
