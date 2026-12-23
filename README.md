# visual-information

A collection of data visualization projects built with **R** and the
**ggplot2** family. Each project lives in its own folder under `projects/`, has a
script that produces its charts, and a README that shows them.

**→ See [PROJECTS.md](PROJECTS.md) for the list of all projects.**

![Example chart from project 001](projects/001-fuel-economy/output/01-engine-size-vs-highway-mpg-16x9.png)

## Repository layout

```
.
├── PROJECTS.md            # index of every project
├── STYLE.md               # style templates, colour tokens, font, footer
├── CLAUDE.md              # conventions for AI coding agents
├── R/
│   ├── theme_vi.R         # shared theme, palettes, footer, save helper
│   ├── style_preview.R    # renders docs/styles/*.png
│   └── packages.R         # package toolkit (keeps renv.lock complete)
├── fonts/                 # iA Writer Quattro + Noto Sans Symbols 2 (SIL OFL)
├── docs/styles/           # style preview images
├── _template/             # copy this to start a new project
├── projects/
│   └── NNN-short-slug/
│       ├── README.md      # question, data, charts, notes
│       ├── analysis.R     # produces everything in output/
│       ├── data/          # raw input files (if not from a package)
│       └── output/        # NN-name-16x9.png + NN-name-9x16.png (committed)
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
`renv.lock`. The chart font ships in `fonts/`, so there's nothing else to
install.

## Run a project

Scripts are run from the repository root:

```sh
Rscript projects/001-fuel-economy/analysis.R
```

Each chart is written to the project's `output/` folder twice: 1920 × 1080
(16:9) and 1080 × 1920 (9:16).

## Start a new project

1. Copy the template, using the next free number:
   ```sh
   cp -R _template projects/002-my-topic
   ```
2. In `analysis.R`, set `project <- "002-my-topic"`, then write the analysis.
3. If you use a package that isn't in the toolkit: `renv::install("pkg")`, add
   it to `R/packages.R`, then `renv::snapshot()`.
4. Run the script and check the images in `output/`.
5. Fill in the project's `README.md` and embed the charts.
6. Add a row to [PROJECTS.md](PROJECTS.md).

## Style

All charts source [`R/theme_vi.R`](R/theme_vi.R). It is built on the colour
tokens of [lukasztyrala.pl](https://lukasztyrala.pl/) and set in iA Writer
Quattro. Details are in [STYLE.md](STYLE.md).

- **Four templates:** `paper` (default, the website look), `card` (white),
  `navy` (dark) and `neutral` (brand-free, 8 colours). Switch with
  `vi_style("navy")`.
- **Theme:** `theme_vi()` sets the background, text, gridlines, the font for
  geom text, and default palettes for any `colour`/`fill` mapping.
  `theme_vi_map()` is the version for maps.
- **Palettes:** `vi_pal` (categorical), `vi_seq` (sequential) and `vi_div`
  (diverging). All were checked for colour-blind safety, with scales such as
  `scale_fill_vi()`, `scale_fill_vi_seq()` and `scale_fill_vi_div()`.
- **Export:** `save_vi()` writes every chart as 1920 × 1080 (16:9) and
  1080 × 1920 (9:16) PNGs. It wraps the title, subtitle and caption to fit,
  and adds a small footer: *✏︎ lukasztyrala.pl* and
  *❋ gh: lukasztyrala/visual-information*.
- **Text:** short headers with key information only; sources and data details
  in a small caption.

![paper style preview](docs/styles/paper-16x9.png)

## Package toolkit

These are pinned in `renv.lock` and listed with notes in
[`R/packages.R`](R/packages.R).

| Purpose | Packages |
|---------|----------|
| Core | ggplot2, dplyr, tidyr, forcats, scales, ragg, systemfonts, here |
| ggplot extensions | patchwork, ggrepel, ggtext, ggforce, ggridges, ggbeeswarm, gghighlight, ggdist, geomtextpath, ggfittext |
| Data import and cleaning | readr, readxl, janitor, lubridate |
| Maps and OpenStreetMap | sf, rnaturalearth, rnaturalearthdata, osmdata, osmextract, maptiles, terra, tidyterra, ggspatial, prettymapr, rosm |
| Animation | gganimate, gifski |
| Interactive (HTML) | ggiraph, plotly, htmlwidgets |

---

<sub>✏︎ [lukasztyrala.pl](https://lukasztyrala.pl/) ·
❋ [gh: lukasztyrala/visual-information](https://github.com/lukasztyrala/visual-information)</sub>
