# CLAUDE.md

Instructions for AI coding agents working in this repository.

## What this repo is

A collection of independent data visualization projects. Every project uses
**R** and **ggplot2** (plus extension packages from the ggplot family, such as
patchwork, ggrepel, ggtext, or scales) to produce static charts. One shared
renv environment covers the whole repo.

## Layout and naming

- Projects live in `projects/NNN-short-slug/`. `NNN` is a zero-padded
  sequence number (001, 002, …). The slug is lowercase kebab-case.
- Each project contains:
  - `README.md`: question, data source, embedded charts, how to run, notes
  - `analysis.R`: the single entry point; it produces every file in `output/`
  - `data/`: raw input files, only when the data doesn't come from a package
  - `output/`: rendered charts named `NN-what-it-shows.png`
- `R/theme_vi.R` holds shared styling. It is the only shared code. Don't add
  project-specific helpers there.
- `_template/` is the starting point for new projects. Keep it working and in
  step with these conventions.
- `PROJECTS.md` is the index of all projects.

## Adding a project (do all steps)

1. `cp -R _template projects/NNN-short-slug` with the next free number.
2. Set `project <- "NNN-short-slug"` in `analysis.R`.
3. Write the analysis. Load data at the top, then one block per chart.
4. For a new package, run `renv::install("pkg")`. Add `library(pkg)` to the
   script, then run `renv::snapshot()` so that `renv.lock` records it.
5. Run `Rscript projects/NNN-short-slug/analysis.R` from the repo root.
6. **Open every PNG and look at it.** Check for clipped text, overlapping
   labels, and wrong ordering before calling it done.
7. Fill in the project `README.md` and embed each chart with alt text.
8. Add a row to `PROJECTS.md`: number, linked title, one-line summary, data,
   status, date added (YYYY-MM-DD).

## Code conventions

- Scripts must run with `Rscript` from the repo root. Build paths with
  `here::here()`; never use `setwd()` or absolute paths.
- Start each script with
  `source(here::here("R", "theme_vi.R"))`.
- Save charts with `save_vi()` (ragg PNG, white background). The default size
  is 8 × 5 in at 200 dpi. Change `height` for tall charts and keep `width = 8`.
- Use the native pipe `|>` and tidyverse verbs. Set seeds for anything random,
  including jitter.
- Load packages with `library()` calls at the top of the script, so that
  `renv::snapshot()` (implicit mode) detects them.
- Don't download data on every run. Fetch it once into `data/`. If you keep a
  fetch script, call it `get-data.R`.

## Chart rules

- **Pick the form for the job, before colour:** bars for magnitude, lines for
  trends, dumbbells for before → after. Use emphasis (one accent colour, the
  rest `vi_ink$muted`) when one series is the story.
- **Titles state the finding.** The subtitle says what is plotted and the
  units. The caption gives the source and any caveats. Wrap long captions with
  `\n` and make sure nothing is clipped.
- **Colour by job:**
  - Categorical: `vi_pal` slots in fixed order, through `scale_colour_vi()` or
    `scale_fill_vi()`. A colour follows its entity, never its rank. Don't use
    more than 8 colours; fold extra categories into "Other" or use small
    multiples.
  - Scatter plots and small multiples: at most the first 3 slots.
  - Sequential: one hue (`vi_seq`), light → dark. For ordered discrete marks
    start no lighter than step `"250"`.
  - Diverging: `vi_div`, blue ↔ red with a grey midpoint.
  - Never use rainbow palettes or default ggplot hues.
- **Never use two y-axes.** Use two charts, facets, or an index to a common
  base instead.
- **Thin marks, quiet chrome:**
  - Bars: `width = vi_mark$bar_width`.
  - Lines: `vi_mark$line`.
  - Points: `shape = 21`, with `size = vi_mark$point`, `stroke = vi_mark$ring`
    and a white `colour` ring.
  - Gridlines: hairline and solid, set through `theme_vi(grid = ...)`.
- **Label selectively.** Label line ends, extremes, or the highlighted series,
  never every point. Drop the value axis only when every bar is labelled.
- **Text uses ink colours** (`vi_ink$text` or `vi_ink$secondary`), never a
  series colour. Two or more series need a legend or direct labels.
- Don't invent data. Simulated values must be labelled as simulated in the
  chart itself.

## Dependencies

- One `renv.lock` at the root covers every project. Restore with
  `renv::restore()`.
- The CRAN mirror is set in `.Rprofile`. Don't change it per project.
- After adding or removing packages, run `renv::snapshot()` and commit
  `renv.lock` together with the code that needs the change.

## Git

- Commit `output/` PNGs so that READMEs display on GitHub.
- Don't commit `renv/library/`, `.Rhistory`, `.RData`, or files over ~50 MB.
  For large data, commit a `get-data.R` script and git-ignore the files.
- One project per commit where practical, for example
  `Add 002-my-topic: <what it shows>`.
