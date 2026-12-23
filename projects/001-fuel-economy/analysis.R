# 001 · Fuel economy of US cars, 1999 vs 2008
# Data: ggplot2::mpg (EPA fuel economy data, 234 models, 1999 and 2008)
# Run from the repository root:  Rscript projects/001-fuel-economy/analysis.R

library(ggplot2)
library(dplyr)
library(tidyr)
library(forcats)

source(here::here("R", "theme_vi.R"))

project <- "001-fuel-economy"
out_dir <- here::here("projects", project, "output")
source_note <- "Source: EPA fuel economy data, via ggplot2::mpg."

# ---- Data -------------------------------------------------------------------

class_labels <- c(
  "2seater" = "2-seater", compact = "Compact", midsize = "Midsize",
  minivan = "Minivan", pickup = "Pickup", subcompact = "Subcompact", suv = "SUV"
)

cars <- mpg |>
  mutate(
    class_label  = class_labels[class],
    manufacturer = tools::toTitleCase(manufacturer),
    is_2seater   = class == "2seater"
  )

# ---- 1. Engine size vs highway mpg (emphasis: the 2-seaters) ---------------

set.seed(1)  # reproducible jitter
p1 <- ggplot(cars, aes(displ, hwy)) +
  geom_point(
    data = filter(cars, !is_2seater),
    position = position_jitter(width = 0.04, height = 0.25, seed = 1),
    shape = 21, size = vi_mark$point, stroke = vi_mark$ring,
    fill = vi_ink$muted, colour = vi_ink$surface
  ) +
  geom_point(
    data = filter(cars, is_2seater),
    position = position_jitter(width = 0.04, height = 0.25, seed = 1),
    shape = 21, size = vi_mark$point + 0.6, stroke = vi_mark$ring,
    fill = vi_ink$accent, colour = vi_ink$surface
  ) +
  annotate(
    "text", x = 6.35, y = 28, hjust = 0.5, vjust = 0, lineheight = 0.95,
    label = "Corvette\n2-seater", size = 3.6, colour = vi_ink$text
  ) +
  scale_x_continuous(
    breaks = 2:7, labels = function(x) paste0(x, " L"),
    expand = expansion(mult = c(0.02, 0.04))
  ) +
  scale_y_continuous(breaks = seq(10, 45, 5), limits = c(10, 45)) +
  labs(
    title = "Bigger engine, lower mpg",
    subtitle = "Highway mpg by engine size, 234 cars",
    x = "Engine displacement", y = "Highway mpg",
    caption = paste(source_note, "Model years 1999 and 2008. Points jittered slightly.")
  ) +
  theme_vi(grid = "both")

save_vi(p1, file.path(out_dir, "01-engine-size-vs-highway-mpg"))

# ---- 2. Average highway mpg by class (ranked bars) --------------------------

by_class <- cars |>
  group_by(class_label) |>
  summarise(hwy = mean(hwy), n = n(), .groups = "drop") |>
  mutate(row_label = sprintf("%s (%d)", class_label, n),
         row_label = fct_reorder(row_label, hwy))

# Bars stay thin in the tall portrait layout too.
p2 <- function(fmt) ggplot(by_class, aes(hwy, row_label)) +
  geom_col(width = if (fmt == "9x16") 0.3 else vi_mark$bar_width, fill = vi_pal[[1]]) +
  geom_text(aes(label = sprintf("%.1f", hwy)), hjust = 0, nudge_x = 0.4,
            size = 3.8, colour = vi_ink$text) +
  geom_vline(xintercept = 0, colour = vi_ink$axis, linewidth = vi_mark$hairline) +
  scale_x_continuous(expand = expansion(mult = c(0, if (fmt == "9x16") 0.2 else 0.08))) +
  labs(
    title = "Small cars go furthest",
    subtitle = "Average highway mpg by vehicle class",
    x = NULL, y = NULL,
    caption = paste(source_note, "Number of models in parentheses.")
  ) +
  theme_vi(grid = "none") +
  theme(axis.text.x = element_blank(),
        axis.text.y = element_text(colour = vi_ink$text, size = rel(1)))

save_vi(p2, file.path(out_dir, "02-highway-mpg-by-class"))

# ---- 3. 1999 vs 2008 by manufacturer (dumbbell) ----------------------------

by_maker <- cars |>
  group_by(manufacturer, year) |>
  summarise(hwy = mean(hwy), .groups = "drop") |>
  mutate(year = factor(year))

maker_order <- by_maker |>
  filter(year == "2008") |>
  arrange(hwy) |>
  pull(manufacturer)

by_maker <- mutate(by_maker, manufacturer = factor(manufacturer, levels = maker_order))
spans <- pivot_wider(by_maker, names_from = year, values_from = hwy, names_prefix = "y")
n_improved <- sum(spans$y2008 > spans$y1999)

year_colours <- c("1999" = vi_seq[["300"]], "2008" = vi_seq[["600"]])

# Landscape: the legend sits in the empty bottom-right of the panel so the 15
# rows get the full height.
p3 <- function(fmt) ggplot(by_maker, aes(hwy, manufacturer)) +
  geom_segment(
    data = spans, aes(x = y1999, xend = y2008, y = manufacturer, yend = manufacturer),
    inherit.aes = FALSE, colour = vi_ink$axis, linewidth = vi_mark$line
  ) +
  geom_point(aes(fill = year), shape = 21,
             size = if (fmt == "16x9") vi_mark$point else vi_mark$point + 0.6,
             stroke = vi_mark$ring, colour = vi_ink$surface) +
  scale_fill_manual(values = year_colours, name = NULL) +
  scale_x_continuous(breaks = seq(15, 35, 5), limits = c(14, 35)) +
  labs(
    title = sprintf("%d of %d makers improved by 2008", n_improved, nrow(spans)),
    subtitle = "Average highway mpg per manufacturer",
    x = "Highway mpg", y = NULL,
    caption = paste(source_note, "Unweighted model averages; Land Rover, Lincoln",
                    "and Mercury have only 1-2 models per year.")
  ) +
  theme_vi(grid = "x") +
  theme(axis.text.y = element_text(colour = vi_ink$text),
        legend.text = element_text(size = rel(1))) +
  if (fmt == "16x9") {
    theme(legend.position = "inside", legend.position.inside = c(1, 0),
          legend.justification.inside = c(1, 0), legend.direction = "horizontal")
  }

save_vi(p3, file.path(out_dir, "03-highway-mpg-1999-vs-2008"))
