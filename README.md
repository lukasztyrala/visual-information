# visual-information

A collection of data visualization projects built with **R** and the
**ggplot2** family. Each project lives in its own folder under `projects/`, has a
script that produces its charts, and a README that shows them.

**→ See [PROJECTS.md](PROJECTS.md) for the list of all projects.**

![Example chart from project 001](projects/001-fuel-economy/output/01-engine-size-vs-highway-mpg.png)

## Repository layout

```
.
├── PROJECTS.md            # index of every project
├── CLAUDE.md              # conventions for AI coding agents
├── R/
│   └── theme_vi.R         # shared theme, colour palette, save helper
├── _template/             # copy this to start a new project
├── projects/
│   └── NNN-short-slug/
│       ├── README.md      # question, data, charts, notes
│       ├── analysis.R     # produces everything in output/
│       ├── data/          # raw input files (if not from a package)
│       └── output/        # rendered charts (committed)
├── renv.lock              # pinned package versions for the whole repo
└── renv/                  # renv bootstrap (library itself is git-ignored)
```

## Setup

Requires R 4.6 or newer.

```sh
git clone https://github.com/lukasztyrala/visual-information.git
cd visual-information
Rscript -e 'renv::restore()'
```

Opening R in the repository root activates [renv](https://rstudio.github.io/renv/)
automatically through `.Rprofile`. If renv isn't installed yet, it installs itself
first. `renv::restore()` installs the exact package versions recorded in
`renv.lock`.

## Run a project

Scripts are run from the repository root:

```sh
Rscript projects/001-fuel-economy/analysis.R
```

Each script writes its PNGs to its project's `output/` folder.

## Start a new project

1. Copy the template, using the next free number:
   ```sh
   cp -R _template projects/002-my-topic
   ```
2. In `analysis.R`, set `project <- "002-my-topic"`, then write the analysis.
3. If you use a new package: `renv::install("pkg")`, then `renv::snapshot()`.
4. Run the script and check the images in `output/`.
5. Fill in the project's `README.md` and embed the charts.
6. Add a row to [PROJECTS.md](PROJECTS.md).

## Shared style

All charts source [`R/theme_vi.R`](R/theme_vi.R), which provides:

- `theme_vi()`: a clean theme with hairline gridlines, left-aligned titles, and
  grey secondary text
- `vi_pal`: eight categorical colours, always used in the same order
- `vi_seq`, `vi_div`: one-hue sequential and blue–red diverging palettes, with
  scales `scale_fill_vi()`, `scale_fill_vi_seq()`, `scale_fill_vi_div()`
- `vi_ink`, `vi_mark`: text colours and mark sizes
- `save_vi()`: PNG export through ragg at 1600 × 1000 px by default

The palette was checked for colour-blind safety. Chart rules are listed in
[CLAUDE.md](CLAUDE.md#chart-rules).
