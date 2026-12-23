# 002 · Biking in Kraków
# Data: ZTP Kraków daily bike counters, ZTP bike infrastructure points,
#       IMGW-PIB weather (Kraków-Balice), OpenStreetMap base map.
# Run from the repository root:  Rscript projects/002-biking-in-krakow/analysis.R
# Needs data/ from get-data.R (base map, weather) and clean-data.R (tidy counts).

library(ggplot2)
library(dplyr)
library(tidyr)
library(readr)
library(lubridate)
library(sf)
library(lpSolve)

source(here::here("R", "theme_vi.R"))

project  <- "002-biking-in-krakow"
data_dir <- here::here("projects", project, "data")
out_dir  <- here::here("projects", project, "output")
source_note  <- "Source: ZTP Kraków daily bike counters, Nov 2016 – Nov 2026."
weather_note <- "Weather: IMGW-PIB, Kraków-Balice."
osm_note     <- "Map: © OpenStreetMap contributors."
outage_note  <- "Counter outages left out."
approx_note  <- "Brożka, Nawojki and Jancarza: approximate locations."

# ---- Data -------------------------------------------------------------------

counters <- read_csv(file.path(data_dir, "counters.csv"), show_col_types = FALSE) |>
  arrange(id)

counts <- read_csv(file.path(data_dir, "counts_daily.csv"), show_col_types = FALSE) |>
  filter(status == "valid") |>
  mutate(counter = factor(counter, levels = counters$counter),
         year = year(date), month = month(date))

weather <- read_csv(file.path(data_dir, "weather_daily.csv"), show_col_types = FALSE)

basemap <- file.path(data_dir, "basemap.gpkg")
layer <- function(name) st_read(basemap, layer = name, quiet = TRUE)
boundary  <- layer("boundary")
streets   <- layer("streets")
cycleways <- layer("cycleways")
rivers    <- layer("rivers")
water     <- layer("water")
rail      <- layer("rail")

pins <- counters |>
  st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
  st_transform(st_crs(boundary))
pins <- bind_cols(st_drop_geometry(pins), as_tibble(st_coordinates(pins))) |>
  mutate(counter = factor(counter, levels = counters$counter))

# Thousands as "1.5k".
lab_k <- function(x) ifelse(abs(x) >= 1000, paste0(x / 1000, "k"), as.character(x))

# Text size in pt for geoms (ggplot wants mm).
pt <- function(x) x / .pt

# A colour mixed towards the surface, e.g. for weekend bars.
tint <- function(col, amount) {
  vapply(col, function(c) grDevices::colorRampPalette(c(c, vi_ink$surface))(101)[round(amount * 100) + 1],
         character(1), USE.NAMES = FALSE)
}

# ---- Charts over the map: layout ------------------------------------------------
# The map fills the panel. Each counter gets a small chart in a slot of a grid
# laid over the map, joined to its location by a leader line. Slots over the
# counters (their convex hull) stay empty, so the locations remain visible.

city_box <- st_bbox(boundary)

# Inches left for the panel once title, subtitle, caption and margins are in
# place, with the labels wrapped the way save_vi() wraps them.
panel_inches <- function(fmt, labels) {
  px <- vi_formats[[fmt]]
  W <- px[["width"]] / vi_dpi
  H <- px[["height"]] / vi_dpi - vi_footer_height
  p <- ggplot() + geom_sf(data = boundary) + coord_sf(datum = NA) + labels + theme_vi_map()
  p <- .vi_wrap_labels(p, max_pt = W * 72 - 40)
  old <- grDevices::dev.cur()
  ragg::agg_png(tempfile(fileext = ".png"), width = W, height = H, units = "in", res = vi_dpi)
  on.exit({
    grDevices::dev.off()
    if (old > 1) grDevices::dev.set(old)
  }, add = TRUE)
  g <- ggplotGrob(p)
  fixed <- function(u, convert) {
    keep <- vapply(seq_along(u), function(i) grid::unitType(u[i]) != "null", logical(1))
    sum(convert(u[keep], "in", valueOnly = TRUE))
  }
  # inches from the image's left edge to the panel's, to put bars on whole pixels
  panel_col <- g$layout$l[grepl("^panel", g$layout$name)][1]
  left <- sum(grid::convertWidth(g$widths[seq_len(panel_col - 1)], "in", valueOnly = TRUE))
  c(w = W - fixed(g$widths, grid::convertWidth), h = H - fixed(g$heights, grid::convertHeight),
    left = left)
}

# Share of segment (x0, y0)-(x1, y1) that lies inside the rectangle (0 to 1).
seg_in_rect <- function(x0, y0, x1, y1, xmin, xmax, ymin, ymax) {
  p <- list(-(x1 - x0), x1 - x0, -(y1 - y0), y1 - y0)
  q <- list(x0 - xmin, xmax - x0, y0 - ymin, ymax - y0)
  t0 <- rep(0, length(x0))
  t1 <- rep(1, length(x0))
  ok <- rep(TRUE, length(x0))
  for (k in 1:4) {
    flat <- p[[k]] == 0
    ok <- ok & !(flat & q[[k]] < 0)
    r <- q[[k]] / p[[k]]
    t0 <- ifelse(!flat & p[[k]] < 0, pmax(t0, r), t0)
    t1 <- ifelse(!flat & p[[k]] > 0, pmin(t1, r), t1)
  }
  ifelse(ok & t0 < t1, t1 - t0, 0)
}

# TRUE where segments a-b and c-d cross.
seg_cross <- function(ax, ay, bx, by, cx, cy, dx, dy) {
  side <- function(px, py, qx, qy, rx, ry) sign((qx - px) * (ry - py) - (qy - py) * (rx - px))
  side(ax, ay, bx, by, cx, cy) * side(ax, ay, bx, by, dx, dy) < 0 &
    side(cx, cy, dx, dy, ax, ay) * side(cx, cy, dx, dy, bx, by) < 0
}

# Assign counters (px, py) to slots (sx, sy) of size w x h. Start from the
# assignment with the shortest total leader length, which keeps leaders from
# crossing; then search nearby assignments for one where no leader runs under
# another chart or along the gap beside one.
place_insets <- function(px, py, sx, sy, w, h, pitch, hug_weight = 4, kicks = 150) {
  n <- length(px)
  m <- length(sx)
  ax <- outer(px, sx, function(p, c) pmin(pmax(p, c - w / 2), c + w / 2))
  ay <- outer(py, sy, function(p, c) pmin(pmax(p, c - h / 2), c + h / 2))
  len <- sqrt((ax - px)^2 + (ay - py)^2)

  # hit[i, k, l]: counter i's leader to slot k runs under the chart in slot l.
  # hug[i, k, l]: how far it runs in the gap beside that chart; crossing a gap
  # is short, following one is long.
  margin <- (pitch - w) / 2
  idx <- expand.grid(i = seq_len(n), k = seq_len(m), l = seq_len(m))
  ex <- ax[cbind(idx$i, idx$k)]
  ey <- ay[cbind(idx$i, idx$k)]
  inside <- function(grow) seg_in_rect(px[idx$i], py[idx$i], ex, ey,
                                       sx[idx$l] - w / 2 - grow, sx[idx$l] + w / 2 + grow,
                                       sy[idx$l] - h / 2 - grow, sy[idx$l] + h / 2 + grow)
  seg_len <- sqrt((ex - px[idx$i])^2 + (ey - py[idx$i])^2)
  hit <- array(inside(-0.02 * h) > 0, dim = c(n, m, m))
  hug <- array(inside(margin) * seg_len, dim = c(n, m, m))

  pairs <- which(upper.tri(diag(n)), arr.ind = TRUE)
  pi <- pairs[, 1]
  pj <- pairs[, 2]
  conflicts <- function(a) {
    ex <- ax[cbind(seq_len(n), a)]
    ey <- ay[cbind(seq_len(n), a)]
    c(crossings = sum(seg_cross(px[pi], py[pi], ex[pi], ey[pi], px[pj], py[pj], ex[pj], ey[pj])),
      under = sum(hit[cbind(pi, a[pi], a[pj])]) + sum(hit[cbind(pj, a[pj], a[pi])]))
  }
  cost <- function(a) {
    along <- sum(hug[cbind(pi, a[pi], a[pj])]) + sum(hug[cbind(pj, a[pj], a[pi])])
    sum(len[cbind(seq_len(n), a)]) + 30 * pitch * sum(conflicts(a)) + hug_weight * along
  }

  # lp.assign() wants a square matrix: pad with counters that cost nothing
  sol <- lp.assign(rbind(len, matrix(0, m - n, m)))$solution
  a <- apply(sol[seq_len(n), , drop = FALSE], 1, which.max)

  # Local search: swap two charts or move one to a free slot while that helps.
  polish <- function(a) {
    best <- cost(a)
    repeat {
      improved <- FALSE
      for (i in seq_len(n - 1)) for (j in (i + 1):n) {
        b <- a
        b[c(i, j)] <- a[c(j, i)]
        cb <- cost(b)
        if (cb < best - 1e-9) { a <- b; best <- cb; improved <- TRUE }
      }
      for (i in seq_len(n)) for (k in setdiff(seq_len(m), a)) {
        b <- a
        b[i] <- k
        cb <- cost(b)
        if (cb < best - 1e-9) { a <- b; best <- cb; improved <- TRUE }
      }
      if (!improved) break
    }
    a
  }
  # Iterated: shake the best layout with three random swaps or moves, polish
  # again, keep the result if it is better.
  a <- polish(a)
  best <- cost(a)
  set.seed(2)
  for (t in seq_len(kicks)) {
    b <- a
    for (r in 1:3) {
      i <- sample.int(n, 1)
      if (runif(1) < 0.5) {
        j <- sample.int(n, 1)
        b[c(i, j)] <- b[c(j, i)]
      } else {
        free <- setdiff(seq_len(m), b)
        b[i] <- free[sample.int(length(free), 1)]
      }
    }
    b <- polish(b)
    cb <- cost(b)
    if (cb < best - 1e-9) { a <- b; best <- cb }
  }

  cf <- conflicts(a)
  lens <- len[cbind(seq_len(n), a)] / pitch
  message(sprintf("  leaders: %d crossing, %d under other charts; length %.1f, longest %.2f (slot pitches)",
                  cf[["crossings"]], cf[["under"]], sum(lens), max(lens)))
  tibble(slot = a, ax = ax[cbind(seq_len(n), a)], ay = ay[cbind(seq_len(n), a)])
}

# Map extent, slots and chart positions for one format. Sizes in inches; the
# tall format has height to spare, so its charts are taller. Both maps use one
# layout, fitted to the smaller of their panels (`map_labels`, set before the
# first map); a map with more room shows a little more of the city around it.
layout_cache <- list()
map_layout <- function(fmt, labels, inset_w = 0.95, inset_h = if (fmt == "9x16") 0.64 else 0.58,
                       gap = 0.06, legend_slots = 2) {
  own <- panel_inches(fmt, labels)
  avail <- Reduce(pmin, lapply(map_labels, function(l) panel_inches(fmt, l)))
  key <- paste(fmt, round(avail, 3), collapse = " ")
  lay <- layout_cache[[key]]
  if (is.null(lay)) {
    lay <- new_layout(fmt, avail, inset_w, inset_h, gap, legend_slots)
    layout_cache[[key]] <<- lay
  }
  mid <- c(mean(lay$ext[c("xmin", "xmax")]), mean(lay$ext[c("ymin", "ymax")]))
  lay$ext <- c(xmin = mid[1] - own[["w"]] * lay$s / 2, xmax = mid[1] + own[["w"]] * lay$s / 2,
               ymin = mid[2] - own[["h"]] * lay$s / 2, ymax = mid[2] + own[["h"]] * lay$s / 2)
  lay$left <- own[["left"]]
  lay$labels <- labels
  lay
}

# Map x to the image's pixel columns and back.
to_px   <- function(x, lay) (lay$left + (x - lay$ext[["xmin"]]) / lay$s) * vi_dpi
from_px <- function(p, lay) lay$ext[["xmin"]] + (p / vi_dpi - lay$left) * lay$s

new_layout <- function(fmt, avail, inset_w, inset_h, gap, legend_slots) {
  s <- 1.02 * max((city_box[["xmax"]] - city_box[["xmin"]]) / avail[["w"]],
                  (city_box[["ymax"]] - city_box[["ymin"]]) / avail[["h"]])  # metres per inch
  # centre on the counters, as far as the whole city stays in the frame
  half_w <- avail[["w"]] * s / 2
  half_h <- avail[["h"]] * s / 2
  cx <- min(max(mean(range(pins$X)), city_box[["xmax"]] - half_w), city_box[["xmin"]] + half_w)
  cy <- min(max(mean(range(pins$Y)), city_box[["ymax"]] - half_h), city_box[["ymin"]] + half_h)
  ext <- c(xmin = cx - half_w, xmax = cx + half_w, ymin = cy - half_h, ymax = cy + half_h)

  cols <- max(1, floor((avail[["w"]] + gap) / (inset_w + gap)))
  rows <- max(1, floor((avail[["h"]] + gap) / (inset_h + gap)))
  w <- (avail[["w"]] - (cols - 1) * gap) / cols * s
  h <- (avail[["h"]] - (rows - 1) * gap) / rows * s
  g <- gap * s
  slots <- expand.grid(col = seq_len(cols), row = seq_len(rows)) |>
    mutate(x = ext[["xmin"]] + w / 2 + (col - 1) * (w + g),
           y = ext[["ymax"]] - h / 2 - (row - 1) * (h + g))

  hull <- pins |>
    st_as_sf(coords = c("X", "Y"), crs = st_crs(boundary)) |>
    st_union() |>
    st_convex_hull() |>
    st_buffer(0.06 * s)
  rect <- function(x, y) st_polygon(list(rbind(
    c(x - w / 2, y - h / 2), c(x + w / 2, y - h / 2), c(x + w / 2, y + h / 2),
    c(x - w / 2, y + h / 2), c(x - w / 2, y - h / 2)
  )))
  rects <- st_sfc(Map(rect, slots$x, slots$y), crs = st_crs(boundary))
  slots$free <- lengths(st_intersects(rects, hull)) == 0

  # Legend: `legend_slots` free slots stacked in a corner.
  for (cr in list(c(cols, rows), c(1, rows), c(cols, 1), c(1, 1))) {
    rr <- if (cr[2] == rows) seq(rows - legend_slots + 1, rows) else seq_len(legend_slots)
    leg <- slots$col == cr[1] & slots$row %in% rr
    if (all(slots$free[leg])) break
  }
  slots$free[leg] <- FALSE
  legend <- c(xmin = min(slots$x[leg]) - w / 2, xmax = max(slots$x[leg]) + w / 2,
              ymin = min(slots$y[leg]) - h / 2, ymax = max(slots$y[leg]) + h / 2)

  cand <- slots[slots$free, ]
  message(fmt, ": ", cols, " x ", rows, " slots, ", nrow(cand), " free for ", nrow(pins), " charts")
  if (nrow(cand) < nrow(pins)) stop("Not enough free slots in ", fmt)
  placed <- place_insets(pins$X, pins$Y, cand$x, cand$y, w, h, pitch = w + g)

  insets <- pins |>
    select(counter, X, Y) |>
    mutate(cx = cand$x[placed$slot], cy = cand$y[placed$slot],
           xmin = cx - w / 2, xmax = cx + w / 2, ymin = cy - h / 2, ymax = cy + h / 2,
           ax = placed$ax, ay = placed$ay)

  list(ext = ext, s = s, insets = insets, legend = legend)
}

# ---- Charts over the map: drawing ----------------------------------------------

name_pt   <- 5     # counter names
small_pt  <- 4.5   # years in the charts
pct_pt    <- 4     # percentage changes in the charts
scale_pt  <- 4.2   # gridline values
legend_pt <- 5.2   # legend text
route_col <- tint(vi_pal[["teal"]], 0.45)  # bike routes, quietly

# Streets lightly, water, railways quietly, bike routes in `routes` (NULL: none).
base_map <- function(routes = NULL) {
  list(
    geom_sf(data = filter(streets, class == "minor"), colour = vi_ink$grid, linewidth = 0.1),
    geom_sf(data = filter(streets, class == "major"), colour = vi_ink$grid, linewidth = 0.3),
    geom_sf(data = water, fill = vi_seq[["200"]], colour = NA),
    geom_sf(data = rivers, colour = vi_seq[["300"]], linewidth = 0.3),
    geom_sf(data = rail, colour = vi_ink$muted, linewidth = 0.15),
    if (!is.null(routes)) geom_sf(data = cycleways, colour = routes, linewidth = 0.15),
    geom_sf(data = boundary, fill = NA, colour = vi_ink$axis, linewidth = 0.35)
  )
}

# Plotting area inside each chart, in map units, and `lx`, the right edge of
# the gridline values in the margin after it. Every chart over the map, on
# both maps, shares one y scale: 0 to `y_top` bikes a day.
inset_area <- function(lay) {
  s <- lay$s
  lay$insets |>
    transmute(counter, px0 = xmin + 0.05 * s, px1 = xmax - 0.14 * s, lx = xmax - 0.05 * s,
              py0 = ymin + 0.05 * s, py1 = ymax - 0.14 * s)
}
y_at <- function(value, py0, py1) py0 + value / y_top * (py1 - py0)

# Leader lines, chart backgrounds and counter names.
inset_frames <- function(lay) {
  d <- lay$insets
  pad <- 0.05 * lay$s
  list(
    geom_segment(data = d, aes(X, Y, xend = ax, yend = ay),
                 colour = vi_ink$axis, linewidth = 0.3),
    geom_rect(data = d, aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax),
              fill = vi_ink$surface, alpha = 0.92, colour = vi_ink$grid, linewidth = 0.2),
    geom_text(data = d, aes(xmin + pad, ymax - 0.04 * lay$s, label = counter),
              hjust = 0, vjust = 1, family = vi_font, fontface = "bold",
              size = pt(name_pt), colour = vi_ink$text)
  )
}

# Baseline and the shared gridlines in each chart, their values at the end of
# each line, in a margin the data never reaches.
inset_axes <- function(area) {
  grid <- tidyr::crossing(area, value = y_grid) |>
    mutate(y = y_at(value, py0, py1))
  list(
    geom_segment(data = grid, aes(px0, y, xend = px1, yend = y),
                 colour = vi_ink$grid, linewidth = 0.2),
    geom_text(data = grid, aes(lx, y, label = lab_k(value)), hjust = 1, vjust = 0.5,
              family = vi_font, size = pt(scale_pt), colour = vi_ink$secondary),
    geom_segment(data = area, aes(px0, py0, xend = px1, yend = py0),
                 colour = vi_ink$axis, linewidth = 0.2)
  )
}

counter_dots <- function() {
  geom_point(data = pins, aes(X, Y), shape = 21, size = 1.3, stroke = 0.35,
             fill = vi_ink$text, colour = vi_ink$surface)
}

# Legend in the legend block, one key per row. `items`: row, kind
# (line, tick, dot, swatch, pair, ramp, text), colour (a list for pair and ramp), size,
# key (the text shown as the key, for text), label.
legend_block <- function(lay, items) {
  s <- lay$s
  b <- lay$legend
  x0 <- b[["xmin"]] + 0.06 * s
  key_w <- 0.13 * s
  row_h <- min(0.11 * s, (b[["ymax"]] - b[["ymin"]] - 0.12 * s) / max(items$row))
  if (!"key" %in% names(items)) items$key <- NA_character_
  items <- items |>
    mutate(y = b[["ymax"]] - 0.1 * s - (row - 1) * row_h,
           lx = x0 + key_w + 0.05 * s)
  ramp <- filter(items, kind == "ramp")
  steps <- if (nrow(ramp)) {
    cols <- ramp$colour[[1]]
    tibble(i = seq_along(cols), colour = unlist(cols)) |>
      mutate(xmin = x0 + (i - 1) * key_w * 1.6 / length(cols),
             xmax = xmin + key_w * 1.6 / length(cols) * 0.8,
             y = ramp$y)
  } else tibble(xmin = numeric(), xmax = numeric(), y = numeric(), colour = character())
  # pair: two half-width swatches side by side
  halves <- filter(items, kind == "pair")
  halves <- if (nrow(halves)) {
    tidyr::unnest_longer(halves, colour, indices_to = "half") |>
      mutate(xmin = x0 + (half - 1) * key_w / 2, xmax = xmin + key_w / 2 - 0.012 * s)
  } else tibble(xmin = numeric(), xmax = numeric(), y = numeric(), colour = character())
  flat <- filter(items, !kind %in% c("ramp", "pair")) |> mutate(colour = unlist(colour))
  list(
    annotate("rect", xmin = b[["xmin"]], xmax = b[["xmax"]], ymin = b[["ymin"]], ymax = b[["ymax"]],
             fill = vi_ink$surface, alpha = 0.92, colour = vi_ink$grid, linewidth = 0.2),
    geom_segment(data = filter(flat, kind == "line"),
                 aes(x0, y, xend = x0 + key_w, yend = y, colour = colour, linewidth = size)),
    geom_segment(data = filter(flat, kind == "tick"),
                 aes(x0 + key_w / 2, y - 0.035 * s, xend = x0 + key_w / 2, yend = y + 0.035 * s,
                     colour = colour, linewidth = size)),
    geom_point(data = filter(flat, kind == "dot"), aes(x0 + key_w / 2, y, fill = colour),
               shape = 21, size = 1.3, stroke = 0.35, colour = vi_ink$surface),
    geom_rect(data = filter(flat, kind == "swatch"),
              aes(xmin = x0, xmax = x0 + key_w, ymin = y - 0.03 * s, ymax = y + 0.03 * s,
                  fill = colour)),
    geom_rect(data = steps, aes(xmin = xmin, xmax = xmax, ymin = y - 0.03 * s, ymax = y + 0.03 * s,
                                fill = colour)),
    geom_rect(data = halves, aes(xmin = xmin, xmax = xmax, ymin = y - 0.03 * s, ymax = y + 0.03 * s,
                                 fill = colour)),
    geom_text(data = filter(items, kind == "text"), aes(x0, y, label = key),
              hjust = 0, vjust = 0.5, family = vi_font, size = pt(legend_pt), colour = vi_ink$text),
    geom_text(data = mutate(items, lx = if_else(kind == "ramp", x0 + key_w * 1.6 + 0.04 * s, lx)),
              aes(lx, y, label = label), hjust = 0, vjust = 0.5,
              family = vi_font, size = pt(legend_pt), colour = vi_ink$secondary)
  )
}

map_keys <- function(routes, first_row) {
  keys <- tibble(
    kind = c("line", "line", "line", "dot"),
    colour = list(routes, vi_seq[["300"]], vi_ink$muted, vi_ink$text),
    size = c(0.5, 0.5, 0.5, NA),
    label = c("Bike routes", "Rivers", "Railways", "Counter")
  )
  if (is.null(routes)) keys <- keys[-1, ]
  mutate(keys, row = first_row + seq_len(n()) - 1)
}

finish_map <- function(p, lay) {
  p +
    scale_colour_identity() +
    scale_fill_identity() +
    scale_linewidth_identity() +
    coord_sf(crs = st_crs(boundary), xlim = lay$ext[c("xmin", "xmax")],
             ylim = lay$ext[c("ymin", "ymax")], expand = FALSE, datum = NA) +
    lay$labels +
    theme_vi_map()
}

# ---- Data for the charts over the map --------------------------------------------

monthly <- counts |>
  group_by(counter, year, month) |>
  summarise(avg = mean(count), days = n(), .groups = "drop") |>
  mutate(avg = if_else(days >= 10, avg, NA_real_)) |>
  # explicit gaps, so lines break at missing months
  group_by(counter, year) |>
  complete(month = 1:12) |>
  ungroup()

season_levels <- c("Spring", "Summer", "Autumn", "Winter")
season_of <- function(month) {
  factor(case_when(
    month %in% 3:5  ~ "Spring",
    month %in% 6:8  ~ "Summer",
    month %in% 9:11 ~ "Autumn",
    TRUE            ~ "Winter"
  ), levels = season_levels)
}
weekly <- counts |>
  mutate(season = season_of(month), wday = wday(date, week_start = 1)) |>
  group_by(counter, season, wday) |>
  summarise(avg = mean(count), .groups = "drop")

# One y scale for every chart on both maps, gridlines every 2k.
y_top  <- ceiling(max(c(monthly$avg, weekly$avg), na.rm = TRUE) / 100) * 100
y_grid <- seq(2000, y_top, by = 2000)
message("Shared y scale: 0 to ", y_top, " bikes a day")

# ---- 1. Where the counters are, and each year's riding ------------------------

full_year <- counters$counter[counters$valid_days >= 365]
peaks <- monthly |>
  filter(counter %in% full_year) |>
  group_by(counter, month) |>
  summarise(avg = mean(avg, na.rm = TRUE), .groups = "drop") |>
  filter(is.finite(avg)) |>
  group_by(counter) |>
  slice_max(avg, n = 1)
message("Peak month, counters with a full year: ",
        paste(names(table(month.abb[peaks$month])), table(month.abb[peaks$month]), collapse = ", "))

years <- sort(unique(monthly$year))
last_year <- max(years)
year_cols <- c(
  grDevices::colorRampPalette(vi_seq[c("300", "500")])(length(years) - 1),
  vi_seq[["700"]]
)
names(year_cols) <- years
high_col <- vi_pal[["ochre"]]
low_col  <- vi_pal[["red"]]

# Highest and lowest year: each month's average against that month's average
# over all years, so years with a missing month compare fairly. Years with 9 or
# more months, counters with 3 or more such years. The current year is
# highlighted already, so it is not marked again.
extremes <- monthly |>
  filter(!is.na(avg)) |>
  group_by(counter, month) |>
  mutate(rel = avg / mean(avg)) |>
  group_by(counter, year) |>
  summarise(months = n(), index = mean(rel), .groups = "drop") |>
  filter(months >= 9) |>
  group_by(counter) |>
  filter(n() >= 3) |>
  summarise(high = year[which.max(index)], low = year[which.min(index)]) |>
  pivot_longer(c(high, low), names_to = "mark", values_to = "year") |>
  filter(year != last_year)

# Current year against the year before, over the months both have (6 or more).
change <- monthly |>
  filter(year %in% c(last_year - 1, last_year), !is.na(avg)) |>
  mutate(when = if_else(year == last_year, "now", "before")) |>
  select(counter, month, when, avg) |>
  pivot_wider(names_from = when, values_from = avg) |>
  filter(!is.na(now), !is.na(before)) |>
  group_by(counter) |>
  summarise(months = n(), change = sum(now) / sum(before) - 1) |>
  filter(months >= 6) |>
  mutate(label = sub("-", "\u2212", sprintf("%+.0f%%", 100 * change)))
message(last_year, " vs ", last_year - 1, ": ",
        paste(change$counter, change$label, collapse = ", "))

labels_1 <- labs(
  title = "Riding peaks in June at 17 of 18 counters",
  subtitle = "Average daily bikes, Jan–Dec, one line per year",
  caption = paste(
    "Peak counted at the 18 counters with a full year of data.",
    sprintf("Change: %d vs %d, same months.", last_year, last_year - 1),
    "Highest and lowest year: against each month's average, years with 9+ months.",
    "Months under 10 valid days and outages left out.",
    "Bora-Komorowskiego stopped in Jan 2026.", approx_note, source_note, osm_note
  )
)
# The seasons map, set here so both maps can share one layout.
labels_3 <- labs(
  title = "Weekends belong to the riverside routes",
  subtitle = "Average daily bikes, Mon–Sun, by season",
  caption = paste(
    "Percentages: a season's average day, all days combined, against the busiest season's.",
    "Each counter's full record (Jancarza: Oct–Nov 2026 only).",
    "Spring: Mar–May, summer: Jun–Aug, autumn: Sep–Nov, winter: Dec–Feb.",
    outage_note, approx_note, source_note, osm_note
  )
)
map_labels <- list(labels_1, labels_3)

p1 <- function(fmt) {
  lay <- map_layout(fmt, labels_1)
  s <- lay$s
  area <- inset_area(lay)
  lines <- monthly |>
    inner_join(area, by = "counter") |>
    left_join(extremes, by = c("counter", "year")) |>
    mutate(x = px0 + (month - 1) / 11 * (px1 - px0),
           y = y_at(avg, py0, py1),
           layer = case_when(year == last_year ~ "current", !is.na(mark) ~ "extreme", TRUE ~ "other"),
           colour = case_when(layer == "current" ~ year_cols[as.character(year)],
                              mark == "high" ~ high_col,
                              mark == "low" ~ low_col,
                              TRUE ~ year_cols[as.character(year)]),
           size = c(current = 0.22, extreme = 0.16, other = 0.1)[layer])
  june <- area |> mutate(x = px0 + 5 / 11 * (px1 - px0))
  path <- function(which) {
    geom_path(data = filter(lines, layer == which),
              aes(x, y, group = interaction(counter, year), colour = colour, linewidth = size),
              lineend = "round", linejoin = "round", na.rm = TRUE)
  }

  # Highest and lowest year: top left, above the early months, or where those
  # run too high, low in the middle, under the summer lines.
  row_h <- 0.062 * s
  label_w <- 0.075 * s + systemfonts::string_width("2025", family = vi_font, size = small_pt,
                                                   res = 720) / 10 / 72 * s
  marks <- extremes |>
    inner_join(area, by = "counter") |>
    arrange(counter, mark) |>
    group_by(counter) |>
    mutate(i = row_number(), n = n()) |>
    ungroup()
  # where a counter's lines run in months m0 to m1: highest and lowest value
  line_range <- function(who, m0, m1) {
    d <- filter(monthly, counter == who, !is.na(avg))
    v <- unlist(lapply(split(d, d$year), function(y) {
      if (nrow(y) < 2) return(y$avg[y$month >= m0 & y$month <= m1])
      approx(y$month, y$avg, xout = seq(m0, m1, length.out = 25))$y
    }))
    range(v, na.rm = TRUE)
  }
  spot <- marks |>
    distinct(counter, n, px0, px1, py0, py1) |>
    rowwise() |>
    mutate(
      span = label_w / ((px1 - px0) / 11),
      box = (0.02 * s + n * row_h) / (py1 - py0) * y_top,  # label height in bikes
      top_ok = line_range(counter, 1, 1 + span)[2] < y_top - box - 100,
      low_ok = line_range(counter, 6.25, 6.25 + span)[1] > box + 100,
      where = if (top_ok || !low_ok) "top" else "low"
    ) |>
    ungroup() |>
    select(counter, where)
  marks <- marks |>
    inner_join(spot, by = "counter") |>
    mutate(x = if_else(where == "top", px0 + 0.01 * s, px0 + 5.25 / 11 * (px1 - px0)),
           y = if_else(where == "top", py1 - 0.02 * s - (i - 0.5) * row_h,
                       py0 + 0.02 * s + (n - i + 0.5) * row_h),
           colour = if_else(mark == "high", high_col, low_col))
  if (any(spot$where == "low")) message("  year labels low in: ", paste(spot$counter[spot$where == "low"], collapse = ", "))
  # Change on last year, at the top right, level with the counter's name.
  change_lab <- change |>
    inner_join(lay$insets, by = "counter") |>
    mutate(x = xmax - 0.05 * s, y = ymax - 0.045 * s)

  keys <- bind_rows(
    tibble(row = 1, kind = "ramp", colour = list(unname(head(year_cols, -1))),
           label = paste(years[1], "–", last_year - 1)),
    tibble(row = 2:4, kind = "line", colour = list(year_cols[[as.character(last_year)]], high_col, low_col),
           size = c(0.22, 0.16, 0.16),
           label = c(as.character(last_year), "Highest year", "Lowest year")),
    tibble(row = 5, kind = "text", colour = list(vi_ink$text), key = "\u00b1%",
           label = paste("vs", last_year - 1)),
    tibble(row = 6, kind = "tick", colour = list(vi_ink$grid), size = 0.5, label = "June"),
    map_keys(route_col, first_row = 7.5)
  )

  p <- ggplot() +
    base_map(route_col) +
    inset_frames(lay) +
    geom_segment(data = june, aes(x, py0, xend = x, yend = py1),
                 colour = vi_ink$grid, linewidth = 0.3) +
    inset_axes(area) +
    path("other") +
    path("extreme") +
    path("current") +
    geom_segment(data = marks, aes(x, y, xend = x + 0.05 * s, yend = y, colour = colour),
                 linewidth = 0.4, lineend = "round") +
    geom_text(data = marks, aes(x + 0.07 * s, y, label = year), hjust = 0, vjust = 0.5,
              family = vi_font, size = pt(small_pt), colour = vi_ink$secondary) +
    geom_text(data = change_lab, aes(x, y, label = label), hjust = 1, vjust = 1,
              family = vi_font, size = pt(pct_pt), colour = vi_ink$text) +
    counter_dots() +
    legend_block(lay, keys)
  finish_map(p, lay)
}

save_vi(p1, file.path(out_dir, "01-counters-by-year"))

# ---- 2. Weather and bike traffic ------------------------------------------------

day_types <- c("Dry, calm", "Dry, windy", "Rain")
day_cols  <- c("Dry, calm" = vi_pal[["ochre"]], "Dry, windy" = vi_pal[["red"]],
               "Rain" = vi_pal[["blue"]])
too_short <- counters$counter[counters$valid_days < 200]

wx <- counts |>
  filter(!counter %in% too_short) |>
  inner_join(weather, by = "date") |>
  filter(!is.na(tmean), !is.na(precip_mm), !is.na(wind_mean)) |>
  mutate(
    counter = droplevels(counter),
    day = factor(case_when(
      precip_mm >= 1 ~ "Rain",
      wind_mean >= 5 ~ "Dry, windy",
      TRUE           ~ "Dry, calm"
    ), levels = day_types)
  )
message("Day types: ", paste(names(table(distinct(wx, date, day)$day)),
                             table(distinct(wx, date, day)$day), collapse = ", "))

r_temp <- wx |>
  group_by(counter) |>
  summarise(r = cor(count, tmean, method = "spearman"), .groups = "drop")

# Loess fit per counter and type of day, drawn over the middle 80% of that
# type's temperatures only: windy days are rare in summer (9 above 20 °C in ten
# years), so a full-range line would be guesswork.
fits <- wx |>
  group_by(counter, day) |>
  group_modify(function(g, key) {
    span <- quantile(g$tmean, c(0.1, 0.9), names = FALSE)
    grid <- seq(span[1], span[2], length.out = 60)
    fit <- loess(count ~ tmean, data = g, span = 0.75)
    tibble(tmean = grid, count = pmax(0, predict(fit, data.frame(tmean = grid))))
  }) |>
  ungroup()

# 0 and the highest round value within the limits.
two_breaks <- function(lim) {
  b <- scales::extended_breaks(n = 4)(lim)
  b <- b[b > 0 & b <= lim[2]]
  c(0, if (length(b)) max(b))
}

# Strip labels that run wider than `max_pt` break at the last hyphen or space.
strip_pt <- 6
wrap_strip <- function(max_pt) {
  as_labeller(function(x) {
    w <- systemfonts::string_width(x, family = vi_font, size = strip_pt,
                                   weight = "bold", res = 720) / 10
    vapply(seq_along(x), function(i) {
      if (w[i] <= max_pt) return(x[i])
      if (grepl("-", x[i])) sub("-([^-]*)$", "-\n\\1", x[i]) else sub(" ([^ ]*)$", "\n\\1", x[i])
    }, character(1))
  })
}

p2 <- function(fmt) {
  wide <- fmt == "16x9"
  ggplot(wx, aes(tmean, count)) +
    geom_point(size = 0.3, alpha = 0.3, stroke = 0, shape = 16, colour = vi_ink$muted) +
    geom_line(data = fits, aes(colour = day), linewidth = 0.28, lineend = "round") +
    geom_label(data = r_temp, aes(x = -Inf, y = Inf, label = sprintf("r = %.2f", r)),
               inherit.aes = FALSE, hjust = -0.08, vjust = 1.15, size = pt(4.5),
               colour = vi_ink$secondary, fill = vi_ink$surface, family = vi_font,
               linewidth = 0, label.padding = unit(1.2, "pt")) +
    facet_wrap(~ counter, ncol = if (wide) 5 else 4, scales = "free_y",
               labeller = wrap_strip(if (wide) 92 else 62)) +
    scale_x_continuous(breaks = if (wide) c(-10, 0, 10, 20) else c(0, 20)) +
    scale_y_continuous(labels = lab_k, breaks = two_breaks,
                       limits = c(0, NA), expand = expansion(mult = c(0, 0.05))) +
    scale_colour_manual(name = NULL, values = day_cols,
                        guide = guide_legend(override.aes = list(linewidth = 0.5))) +
    labs(
      title = "Wind cuts riding almost as much as rain",
      subtitle = "Daily bikes by mean daily temperature (°C)",
      x = NULL, y = NULL,
      caption = paste(
        "Grey: all days. Lines: loess fit by type of day, over the middle 80% of its",
        "temperatures. Rain: 1 mm or more; windy: dry with mean wind of 5 m/s or more.",
        "r: Spearman correlation of bikes with temperature.",
        sprintf("Jancarza left out (%d days).", sum(counts$counter == "Jancarza")),
        outage_note, weather_note, source_note
      )
    ) +
    theme_vi(grid = "both") +
    theme(
      # names start above the y labels and may run past the panel edge
      strip.text = element_text(size = strip_pt, vjust = 0, lineheight = 0.95,
                                margin = margin(b = 4, l = -12)),
      strip.clip = "off",
      axis.text = element_text(size = 5.5),
      panel.spacing.x = unit(10, "pt"),
      panel.spacing.y = unit(6, "pt"),
      # in the empty slot after the last panel
      legend.position = "inside",
      legend.position.inside = c(1, 0),
      legend.justification = c(1, 0),
      legend.direction = "vertical",
      legend.text = element_text(size = 5.5),
      legend.key.size = unit(8, "pt")
    )
}

save_vi(p2, file.path(out_dir, "02-weather-and-traffic"))

# ---- 3. Day of week by season -------------------------------------------------

# One blue, shaded by season: winter lightest, summer darkest. Weekends one
# step lighter than their season's weekdays.
season_cols <- c(Spring = vi_seq[["500"]], Summer = vi_seq[["700"]],
                 Autumn = vi_seq[["400"]], Winter = vi_seq[["300"]])
weekend_cols <- c(Spring = vi_seq[["400"]], Summer = vi_seq[["600"]],
                  Autumn = vi_seq[["300"]], Winter = vi_seq[["200"]])

weekly <- weekly |>
  mutate(colour = unname(if_else(wday >= 6, weekend_cols[as.character(season)],
                                 season_cols[as.character(season)])))

# Each season's average day, all days combined, against the counter's busiest
# season. Percentages, not counts: counters range from ~100 to ~4,000 a day.
season_drop <- counts |>
  mutate(season = season_of(month)) |>
  group_by(counter, season) |>
  summarise(avg = mean(count), .groups = "drop") |>
  group_by(counter) |>
  filter(n() > 1) |>
  mutate(change = avg / max(avg) - 1) |>
  ungroup() |>
  filter(change < 0) |>
  mutate(label = sub("-", "\u2212", sprintf("%+.0f%%", 100 * change)))
message("Season drops: ", paste(range(season_drop$label), collapse = " to "))

p3 <- function(fmt) {
  lay <- map_layout(fmt, labels_3)
  area <- inset_area(lay)

  # Bars on whole pixels, so every bar and every gap renders the same: 28 bars
  # at a whole-pixel pitch, seasons set apart by `sep` more pixels.
  width_px <- floor(min(to_px(area$px1, lay) - to_px(area$px0, lay)))
  pitch <- floor(width_px / 28)
  sep <- floor((width_px - 28 * pitch) / 3)
  while (sep < ceiling(pitch / 2) && pitch > 2) {
    pitch <- pitch - 1
    sep <- floor((width_px - 28 * pitch) / 3)
  }
  bar <- max(1, round(0.67 * pitch))
  group_left <- function(px0, season) round(to_px(px0, lay)) + (as.integer(season) - 1) * (7 * pitch + sep)

  bars <- weekly |>
    inner_join(area, by = "counter") |>
    mutate(left = group_left(px0, season) + (wday - 1) * pitch,
           xmin = from_px(left, lay), xmax = from_px(left + bar, lay),
           ymin = py0, ymax = y_at(avg, py0, py1))
  drops <- season_drop |>
    inner_join(area, by = "counter") |>
    inner_join(weekly |> group_by(counter, season) |> summarise(top = max(avg), .groups = "drop"),
               by = c("counter", "season")) |>
    # one row along the top of the chart, centred over each season
    mutate(x = from_px(group_left(px0, season) + (6 * pitch + bar) / 2, lay),
           y = py1 - 0.04 * lay$s,
           clear = y_at(top, py0, py1) < y - 0.03 * lay$s)
  if (!all(drops$clear)) {
    message("  season labels touch bars in: ", paste(unique(drops$counter[!drops$clear]), collapse = ", "))
  }

  keys <- bind_rows(
    tibble(row = 1:4, kind = "pair",
           colour = Map(c, unname(season_cols), unname(weekend_cols)),
           label = season_levels),
    tibble(row = 5:6, kind = "text", colour = list(vi_ink$text, vi_ink$text),
           key = c("", "\u2212%"), label = c("Lighter: Sat–Sun", "vs busiest season")),
    map_keys(NULL, first_row = 7.5)
  )

  p <- ggplot() +
    base_map() +
    inset_frames(lay) +
    inset_axes(area) +
    geom_rect(data = bars, aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax,
                               fill = colour)) +
    geom_text(data = drops, aes(x, y, label = label), hjust = 0.5, vjust = 0.5,
              family = vi_font, size = pt(pct_pt), colour = vi_ink$secondary) +
    counter_dots() +
    legend_block(lay, keys)
  finish_map(p, lay)
}

save_vi(p3, file.path(out_dir, "03-weekdays-by-season"))
