# 002 · Clean the source data into tidy files in data/
#   counts_daily.csv   date, counter, count (NA = missing or outage), status
#   weather_daily.csv  date, tmax, tmin, tmean, tground, precip_mm, wind_mean, gust_max
#   counters.csv       id, counter, lon, lat, location, first, last, valid_days
# Run from the repository root:  Rscript projects/002-biking-in-krakow/clean-data.R
# Needs data/basemap.gpkg and data/weather_imgw.csv from get-data.R.

library(readr)
library(dplyr)
library(tidyr)
library(sf)

project  <- "002-biking-in-krakow"
src_dir  <- here::here("projects", project, "sources")
data_dir <- here::here("projects", project, "data")

# ---- Daily counts and weather ------------------------------------------------
# One row per day. Counter columns are named after the street the counter sits
# on and hold whole numbers. Weather columns use a decimal comma ("14,2"), so
# everything is read as text first and parsed explicitly.

raw <- read_csv(file.path(src_dir, "Liczniki - dzienne.csv"),
                col_types = cols(.default = col_character()))

weather_cols <- c(
  tmax      = "Maksymalna temperatura dobowa [°C]",
  tmin      = "Minimalna temperatura dobowa [°C]",
  tmean     = "Średnia temperatura dobowa [°C]",
  tground   = "Temperatura minimalna przy gruncie [°C]",
  precip_mm = "Suma dobowa opadów [mm]"
)
counter_cols <- setdiff(names(raw), c("Date", weather_cols))

decimal_comma <- locale(decimal_mark = ",", grouping_mark = " ")

weather_file <- raw |>
  transmute(date = as.Date(Date), !!!rlang::syms(weather_cols)) |>
  mutate(across(-date, \(x) parse_double(x, locale = decimal_comma)))

counts <- raw |>
  select(date = Date, all_of(counter_cols)) |>
  pivot_longer(-date, names_to = "counter", values_to = "count") |>
  mutate(date = as.Date(date), count = parse_integer(count))

# ---- Outages -----------------------------------------------------------------
# A counter on a city bike route never sees a true zero, so 0 = outage.
# Partial outages are judged against the rest of the city, so that heavy-snow
# days (when every counter drops) stay in. On days when the other counters ride
# at least half their usual level, a counter is out if it is
#   - within 3 days of a zero or a gap and below 25% or above 200% of its usual
#     level (29-day median of its non-zero days), or
#   - below 5% of its usual level on any day.
# Genuine peaks and dips elsewhere are kept.

rolling_median <- function(x, half = 14) {
  n <- length(x)
  vapply(seq_len(n), function(i) {
    w <- x[max(1, i - half):min(n, i + half)]
    if (all(is.na(w))) NA_real_ else stats::median(w, na.rm = TRUE)
  }, numeric(1))
}

near <- function(flag, days = 3) {
  idx <- which(flag)
  out <- rep(FALSE, length(flag))
  for (k in -days:days) out[pmin(pmax(idx + k, 1), length(flag))] <- TRUE
  out
}

counts <- counts |>
  group_by(counter) |>
  arrange(date, .by_group = TRUE) |>
  mutate(
    zero   = !is.na(count) & count == 0,
    gap    = zero | is.na(count),
    median = rolling_median(if_else(zero, NA_integer_, count)),
    ratio  = count / median
  ) |>
  group_by(date) |>
  mutate(city = median(ratio[!gap], na.rm = TRUE)) |>
  group_by(counter) |>
  mutate(
    normal = !is.na(city) & city >= 0.5,
    edge   = near(gap) & !gap & normal & !is.na(ratio) & (ratio < 0.25 | ratio > 2),
    low    = !gap & normal & !is.na(ratio) & ratio < 0.05,
    status = case_when(
      is.na(count) ~ "no data",
      zero         ~ "outage (zero)",
      edge | low   ~ "outage (partial day)",
      TRUE         ~ "valid"
    ),
    count = if_else(status == "valid", count, NA_integer_)
  ) |>
  ungroup() |>
  select(date, counter, count, status)

# Keep each counter from its first to its last day with any data.
counts <- counts |>
  group_by(counter) |>
  filter(date >= min(date[status != "no data"]), date <= max(date[status != "no data"])) |>
  ungroup()

# ---- Counter locations -------------------------------------------------------
# 17 counters are points in the ZTP infrastructure GeoJSON (typ "licznik
# rowerowy", matched on nazwa). Brożka, Nawojki and Jancarza are missing there
# and get approximate locations from OpenStreetMap (get-data.R).

ztp <- st_read(file.path(src_dir, "Infrastruktura_rowerowa_ZTP.geojson"), quiet = TRUE) |>
  filter(typ == "licznik rowerowy") |>
  st_zm() |>  # GeoJSON points carry a Z of 0
  transmute(counter = nazwa, location = "ZTP")

approx <- st_read(file.path(data_dir, "basemap.gpkg"), layer = "counters_approx", quiet = TRUE) |>
  st_transform(4326) |>
  st_set_geometry("geometry") |>  # GeoPackage calls it "geom"
  transmute(counter, location = "approximate (OSM)")

locations <- bind_rows(ztp, approx)
xy <- st_coordinates(locations)

counters <- tibble(id = seq_along(counter_cols), counter = counter_cols) |>
  left_join(
    tibble(counter = locations$counter, location = locations$location,
           lon = round(xy[, 1], 6), lat = round(xy[, 2], 6)),
    by = "counter"
  ) |>
  left_join(
    counts |>
      group_by(counter) |>
      summarise(first = min(date), last = max(date),
                valid_days = sum(status == "valid"), .groups = "drop"),
    by = "counter"
  )

stopifnot(!anyNA(counters$lon))

# ---- Weather -----------------------------------------------------------------
# The file's weather columns are IMGW-PIB daily data for Kraków-Balice, but they
# stop on 2026-02-28 and have no wind. weather_daily.csv uses the IMGW series
# from get-data.R instead: same station, the whole period, plus wind.

weather <- read_csv(file.path(data_dir, "weather_imgw.csv"), show_col_types = FALSE) |>
  select(date, tmax, tmin, tmean, tground, precip_mm, wind_mean, gust_max)

agree <- inner_join(weather_file, weather, by = "date", suffix = c("_file", "_imgw")) |>
  filter(!is.na(tmean_file)) |>
  summarise(days = n(), same = sum(tmean_file == tmean_imgw & precip_mm_file == precip_mm_imgw,
                                   na.rm = TRUE))
message(sprintf("File weather vs IMGW: identical on %d of %d days (%.1f%%)",
                agree$same, agree$days, 100 * agree$same / agree$days))

# ---- Save --------------------------------------------------------------------

write_csv(counts, file.path(data_dir, "counts_daily.csv"))
write_csv(weather, file.path(data_dir, "weather_daily.csv"))
write_csv(counters, file.path(data_dir, "counters.csv"))

message("Saved counts_daily.csv, weather_daily.csv, counters.csv to ", data_dir)
print(count(counts, status))
print(counters, n = Inf)
cat("Weather days:", nrow(weather), "| missing:", sum(is.na(weather$tmean)), "\n")
