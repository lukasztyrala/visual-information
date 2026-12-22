# NNN · Project title
# Data: where it comes from (package dataset, URL, file in data/)
# Run from the repository root:  Rscript projects/NNN-short-slug/analysis.R

library(ggplot2)
library(dplyr)

source(here::here("R", "theme_vi.R"))
# vi_style("card")  # optional: "paper" (default), "card", "navy", "neutral"

project <- "NNN-short-slug"  # must match this folder's name
data_dir <- here::here("projects", project, "data")
out_dir  <- here::here("projects", project, "output")
source_note <- "Source: ..."

# ---- Data -------------------------------------------------------------------

# Load and tidy the data here. Keep raw files in data/ untouched; derive
# everything else in code.
df <- mpg

# ---- 1. First chart ---------------------------------------------------------

p1 <- ggplot(df, aes(displ, hwy)) +
  geom_point(shape = 21, size = vi_mark$point, stroke = vi_mark$ring,
             fill = vi_pal[["blue"]], colour = vi_ink$surface) +
  labs(
    title = "A title that states the finding",
    subtitle = "What is plotted, and the units",
    x = "X axis", y = "Y axis",
    caption = source_note
  ) +
  theme_vi(grid = "both")

save_vi(p1, file.path(out_dir, "01-first-chart.png"))
