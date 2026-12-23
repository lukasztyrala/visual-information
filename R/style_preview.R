# Renders a preview sheet for each style in R/theme_vi.R to docs/styles/.
# Run from the repository root:  Rscript R/style_preview.R

library(ggplot2)
library(dplyr)
library(patchwork)

source(here::here("R", "theme_vi.R"))

out_dir <- here::here("docs", "styles")

preview <- function(style) {
  vi_style(style)
  n_cat <- min(length(vi_pal), 5)

  # Categorical: five economic series indexed 0-1, one colour each.
  series <- c(pce = "Spending", pop = "Population", psavert = "Savings",
              uempmed = "Job search", unemploy = "Unemployed")
  econ <- economics_long |>
    filter(variable %in% names(series)[seq_len(n_cat)]) |>
    mutate(variable = factor(series[as.character(variable)], levels = series))

  # Panel titles sit below the sheet title in size.
  panel_titles <- theme(plot.title = element_text(size = rel(0.8)),
                        plot.subtitle = element_text(size = rel(0.7)))

  p_cat <- ggplot(econ, aes(date, value01, colour = variable)) +
    geom_line(linewidth = vi_mark$line) +
    scale_y_continuous(labels = scales::label_percent()) +
    labs(title = "Categorical", subtitle = "vi_pal",
         x = NULL, y = NULL, colour = NULL) +
    theme_vi(base_size = 10) +
    panel_titles +
    guides(colour = guide_legend(nrow = 2))

  # Sequential: a density surface.
  p_seq <- ggplot(faithfuld, aes(waiting, eruptions, fill = density)) +
    geom_raster() +
    scale_fill_vi_seq(guide = "none") +
    scale_x_continuous(expand = c(0, 0)) +
    scale_y_continuous(expand = c(0, 0)) +
    labs(title = "Sequential", subtitle = "vi_seq",
         x = "Waiting time (min)", y = "Eruption (min)") +
    theme_vi(base_size = 10, grid = "none") +
    panel_titles

  # Diverging: highway mpg by class relative to the overall mean.
  gap <- mpg |>
    group_by(class) |>
    summarise(diff = mean(hwy) - mean(mpg$hwy), .groups = "drop") |>
    mutate(class = reorder(class, diff), side = if_else(diff >= 0, "high", "low"))

  p_div <- ggplot(gap, aes(diff, class, fill = side)) +
    geom_col(width = vi_mark$bar_width) +
    geom_vline(xintercept = 0, colour = vi_ink$axis, linewidth = vi_mark$hairline) +
    scale_x_continuous(breaks = c(-5, 0, 5)) +
    scale_fill_manual(values = c(low = vi_div[["low"]], high = vi_div[["high"]]),
                      guide = "none") +
    labs(title = "Diverging", subtitle = "vi_div",
         x = "Highway mpg vs average", y = NULL) +
    theme_vi(base_size = 10, grid = "x") +
    panel_titles

  # Side by side in 16:9, stacked in 9:16.
  sheet <- function(fmt) {
    panels <- if (fmt == "16x9") (p_cat | p_seq | p_div) else (p_cat / p_seq / p_div)
    panels + plot_annotation(
      title = sprintf("vi_style(\"%s\")", style),
      caption = "Data: ggplot2 economics_long, faithfuld, mpg.",
      # inner plots already carry the side margins
      theme = theme_vi() + theme(plot.margin = margin(10, 0, 6, 0))
    )
  }

  save_vi(sheet, file.path(out_dir, style))
}

for (s in names(vi_styles)) preview(s)
