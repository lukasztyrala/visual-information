# CLAUDE.md

Instructions for AI coding agents working in this repository.

## What this repo is

A collection of independent data visualization projects. Every project uses
**R** and **ggplot2** (plus extension packages from the ggplot family) to
produce charts, mostly static PNGs. One shared renv environment covers the
whole repo. Charts carry the visual identity of
[lukasztyrala.pl](https://lukasztyrala.pl/). See `STYLE.md`.

## Layout and naming

- Projects live in `projects/NNN-short-slug/`. `NNN` is a zero-padded
  sequence number (001, 002, …). The slug is lowercase kebab-case.
- Each project contains:
  - `README.md`: question, data source, embedded charts, how to run, notes,
    and the credit footer
  - `analysis.R`: the single entry point; it produces every file in `output/`
  - `data/`: raw input files, only when the data doesn't come from a package
  - `output/`: rendered charts, each in two formats:
    `NN-what-it-shows-16x9.png` and `NN-what-it-shows-9x16.png`
- Shared code lives in `R/`:
  - `theme_vi.R`: styles, theme, scales, footer, `save_vi()`. Don't add
    project-specific helpers here.
  - `packages.R`: the package toolkit. Never sourced; renv reads it.
  - `style_preview.R`: renders `docs/styles/*.png`. Re-run it after any
    change to `theme_vi.R`.
- `fonts/` holds the chart font (iA Writer Quattro) and the footer icon font
  (Noto Sans Symbols 2), both SIL OFL. Keep each licence next to its font
  files.
- `_template/` is the starting point for new projects. Keep it working and in
  step with these conventions.
- `PROJECTS.md` is the index of all projects.

## Adding a project (do all steps)

1. `cp -R _template projects/NNN-short-slug` with the next free number.
2. Set `project <- "NNN-short-slug"` in `analysis.R`. Also replace the slug in
   the README footer link.
3. Write the analysis. Load data at the top, then one block per chart.
4. If you need a package that isn't in `R/packages.R`: run
   `renv::install("pkg")`, add it to `R/packages.R` with a short comment, add
   `library(pkg)` to the script, then run `renv::snapshot()`.
5. Run `Rscript projects/NNN-short-slug/analysis.R` from the repo root.
6. **Open every PNG, both formats, and look at it.** Check for clipped text,
   overlapping labels, wrong ordering, and that the footer is present before
   calling it done.
7. **If a chart doesn't fit one of the formats, ask the user what to do
   before working around it.** That covers too many rows or categories for
   1080 px of height, or labels that can't fit 1080 px of width. Offer
   options: split the chart, show the top N, facet, or a different form.
8. Fill in the project `README.md`:
   - Keep the intro brief.
   - Embed the 16:9 image with alt text and link the 9:16 version under it.
   - Put data details in the small `<sub>` block.
   - Keep the footer that credits ✏︎ lukasztyrala.pl and
     ❋ gh: lukasztyrala/visual-information.
9. Add a row to `PROJECTS.md`: number, linked title, one-line summary, data,
   status, date added (YYYY-MM-DD).

## Code conventions

- Scripts must run with `Rscript` from the repo root. Build paths with
  `here::here()`; never use `setwd()` or absolute paths.
- Start each script with `source(here::here("R", "theme_vi.R"))`. If you want
  a style other than `paper`, call `vi_style("card" | "navy" | "neutral")`
  before building any plot.
- Save every chart with `save_vi(plot, file.path(out_dir, "NN-name"))`:
  - It writes 1920 × 1080 (`-16x9`) and 1080 × 1920 (`-9x16`) PNGs at
    240 dpi, with the repository footer. Never turn the footer off for
    project outputs.
  - It wraps the title, subtitle and caption to the image width.
  - It accepts patchwork objects. When the two formats need different
    layouts (stacked panels, bar width, legend position, axis expansion for
    labels), pass `function(fmt) ...` that returns the plot for `"16x9"` or
    `"9x16"`.
- For outputs that `save_vi()` doesn't make (gganimate GIFs, ggiraph or plotly
  HTML), put the credit in the caption with `vi_footer_text()`.
- Use the native pipe `|>` and tidyverse verbs. Set seeds for anything random,
  including jitter.
- Load packages with `library()` calls at the top of the script, so that
  `renv::snapshot()` (implicit mode) detects them.
- Don't download data on every run. Fetch it once into `data/`. If you keep a
  fetch script, call it `get-data.R`. Cache map tiles and OSM queries the same
  way.

## Chart rules

- **Pick the form for the job, before colour:** bars for magnitude, lines for
  trends, dumbbells for before → after. Use emphasis (`vi_ink$accent` for the
  story, `vi_ink$muted` for the rest) when one series is the story.
- **Headers: key information only.**
  - The title is the finding in a few words, e.g. "Small cars go furthest".
  - The subtitle is a brief note of what is plotted and the units, e.g.
    "Average highway mpg by vehicle class".
  - Don't use introductory sentences, and don't repeat what the axes say.
- **Sources and data details go in the caption**, which theme_vi() renders
  small (6.5 pt) but readable: source, years, sample notes, caveats.
- **Colour by job.** Use the active style's tokens and never hard-code hex
  values in a project:
  - Categorical: `vi_pal` slots in order. Unscaled `colour`/`fill` mappings
    get them automatically; use `scale_colour_vi()` or `scale_fill_vi()` for
    control. A colour follows its entity, never its rank. The brand styles
    have **5 slots**; past that, fold into "Other", facet, or use
    `vi_style("neutral")` (8 slots).
  - Scatter plots, maps and small multiples: at most the first 3 slots.
  - Sequential: `vi_seq`, one hue. For ordered discrete marks, use steps
    `"300"` and above.
  - Diverging: `vi_div`, blue ↔ red with a neutral midpoint.
  - Never use rainbow palettes or default ggplot hues.
- **Never use two y-axes.** Use two charts, facets, or an index to a common
  base instead.
- **Thin marks, quiet chrome:**
  - Bars: `width = vi_mark$bar_width`.
  - Lines: `vi_mark$line`.
  - Points: `shape = 21`, with `size = vi_mark$point`, `stroke = vi_mark$ring`
    and `colour = vi_ink$surface`.
  - Gridlines: set through `theme_vi(grid = ...)`.
- **Label selectively.** Label line ends, extremes, or the highlighted series,
  never every point. Drop the value axis only when every bar is labelled.
- **Text uses ink colours** (`vi_ink$text` or `vi_ink$secondary`), never a
  series colour. Two or more series need a legend or direct labels.
- **Maps:**
  - Use `theme_vi_map()`.
  - Any chart that uses OpenStreetMap data or tiles (osmdata, osmextract,
    maptiles, ggspatial) must say "© OpenStreetMap contributors" in the
    caption.
  - Pick a tile zoom that matches the output size. For a city-scale area on
    an 8 in chart, zoom 15–16.
- Don't invent data. Simulated values must be labelled as simulated in the
  chart itself.

## Dependencies

- One `renv.lock` at the root covers every project. Restore with
  `renv::restore()`.
- `R/packages.R` lists the toolkit: core, ggplot extensions, data import,
  maps and OSM, animation, interactive. Check it before installing anything
  new.
- The CRAN mirror is set in `.Rprofile`. Don't change it per project.
- After adding or removing packages, run `renv::snapshot()` and commit
  `renv.lock` together with the code that needs the change.

## Git

- Commit `output/` PNGs so that READMEs display on GitHub.
- Don't commit `renv/library/`, `.Rhistory`, `.RData`, or files over ~50 MB.
  For large data, commit a `get-data.R` script and git-ignore the files.
- One project per commit where practical, for example
  `Add 002-my-topic: <what it shows>`.
