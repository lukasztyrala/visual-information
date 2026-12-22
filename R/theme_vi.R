# Shared visual style for every project in this repository.
#
# Source it at the top of a project script:
#   source(here::here("R", "theme_vi.R"))
#
# Provides: colour tokens (vi_pal, vi_seq, vi_div, vi_ink), mark sizes (vi_mark),
# theme_vi(), discrete/continuous colour scales, and save_vi() for PNG export.

# ---- Colour tokens ----------------------------------------------------------

# Categorical slots: assign in this order, never cycle or invent a 9th colour.
# Scatter plots and small multiples: use at most the first three slots.
vi_pal <- c(
  blue    = "#257de0",
  orange  = "#f47230",
  aqua    = "#00b894",
  yellow  = "#f2a600",
  magenta = "#ee7fac",
  green   = "#008a17",
  violet  = "#6a4ce2",
  red     = "#ec4647"
)

# Sequential ramp (one hue, light -> dark) for magnitude.
# For ordered discrete marks start no lighter than "250".
vi_seq <- c(
  "100" = "#cce3fd", "150" = "#b6d5f8", "200" = "#9dc8f7", "250" = "#84b9f3",
  "300" = "#6aabf1", "350" = "#519ced", "400" = "#338ced", "450" = "#257de0",
  "500" = "#2370cd", "550" = "#1b64be", "600" = "#1757ac", "650" = "#0f4a96",
  "700" = "#0e3d7e"
)

# Diverging: blue <-> red with a neutral grey midpoint.
vi_div <- c(low = "#257de0", mid = "#efefef", high = "#ec4647")

# Chart chrome and text inks. Text never uses a series colour.
vi_ink <- list(
  surface   = "#ffffff",
  text      = "#191919",  # titles, direct labels
  secondary = "#666666",  # axis text, subtitle, legend, caption
  grid      = "#e7e7e7",  # hairline gridlines
  axis      = "#c2c2c2",  # baseline / axis rule
  muted     = "#c2c2c2"   # de-emphasised marks in an emphasis chart
)

# ---- Mark sizes (ggplot units, tuned for save_vi() defaults) --------------

vi_mark <- list(
  line      = 0.55,  # data line, ~2px on screen
  hairline  = 0.25,  # gridlines, connectors
  reference = 0.4,   # dashed reference line
  point     = 2.6,   # marker diameter, >= 8px on screen
  ring      = 0.6,   # white ring around markers (use shape = 21)
  bar_width = 0.45   # keeps bars thin; leftover band space is air
)

# ---- Theme ------------------------------------------------------------------

theme_vi <- function(base_size = 12, base_family = "", grid = c("y", "x", "both", "none")) {
  grid <- match.arg(grid)
  hair <- ggplot2::element_line(colour = vi_ink$grid, linewidth = vi_mark$hairline)
  blank <- ggplot2::element_blank()

  ggplot2::theme_minimal(base_size = base_size, base_family = base_family) +
    ggplot2::theme(
      plot.background    = ggplot2::element_rect(fill = vi_ink$surface, colour = NA),
      panel.background   = ggplot2::element_rect(fill = vi_ink$surface, colour = NA),
      text               = ggplot2::element_text(colour = vi_ink$text),
      plot.title         = ggplot2::element_text(size = ggplot2::rel(1.25), face = "bold",
                                                 margin = ggplot2::margin(b = 4)),
      plot.subtitle      = ggplot2::element_text(colour = vi_ink$secondary,
                                                 margin = ggplot2::margin(b = 12)),
      plot.caption       = ggplot2::element_text(colour = vi_ink$secondary,
                                                 size = ggplot2::rel(0.8), hjust = 0,
                                                 margin = ggplot2::margin(t = 12)),
      plot.title.position   = "plot",
      plot.caption.position = "plot",
      axis.text          = ggplot2::element_text(colour = vi_ink$secondary),
      axis.title         = ggplot2::element_text(colour = vi_ink$secondary,
                                                 size = ggplot2::rel(0.9)),
      axis.ticks         = blank,
      panel.grid.minor   = blank,
      panel.grid.major.x = if (grid %in% c("x", "both")) hair else blank,
      panel.grid.major.y = if (grid %in% c("y", "both")) hair else blank,
      legend.position    = "top",
      legend.justification = "left",
      legend.location    = "plot",
      legend.title       = ggplot2::element_text(colour = vi_ink$secondary),
      legend.text        = ggplot2::element_text(colour = vi_ink$secondary),
      legend.margin      = ggplot2::margin(0, 0, 0, 0),
      plot.margin        = ggplot2::margin(16, 20, 12, 16)
    )
}

# ---- Scales -----------------------------------------------------------------

# Categorical colour in fixed slot order. Errors if there are more than 8 levels:
# fold the tail into "Other" or facet instead.
scale_colour_vi <- function(...) ggplot2::scale_colour_manual(values = unname(vi_pal), ...)
scale_fill_vi   <- function(...) ggplot2::scale_fill_manual(values = unname(vi_pal), ...)
scale_color_vi  <- scale_colour_vi

# Sequential (magnitude) and diverging (polarity) continuous scales.
scale_fill_vi_seq <- function(...) ggplot2::scale_fill_gradientn(colours = unname(vi_seq), ...)
scale_colour_vi_seq <- function(...) ggplot2::scale_colour_gradientn(colours = unname(vi_seq), ...)
scale_fill_vi_div <- function(midpoint = 0, ...) {
  ggplot2::scale_fill_gradient2(low = vi_div[["low"]], mid = vi_div[["mid"]],
                                high = vi_div[["high"]], midpoint = midpoint, ...)
}

# ---- Export -----------------------------------------------------------------

# Saves a PNG with ragg (crisp text, consistent across platforms).
# 8 x 5 in at 200 dpi = 1600 x 1000 px, sharp when GitHub shows it ~800 px wide.
save_vi <- function(plot, path, width = 8, height = 5, dpi = 200) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  ggplot2::ggsave(path, plot, width = width, height = height, units = "in",
                  dpi = dpi, device = ragg::agg_png, bg = vi_ink$surface)
  message("Saved ", path)
  invisible(path)
}
