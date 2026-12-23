# Styles

Chart styling for this repository lives in [`R/theme_vi.R`](R/theme_vi.R). The
colours come from the tokens of [lukasztyrala.pl](https://lukasztyrala.pl/)
(`src/styles/main.css` in
[lukasztyrala.github.io](https://github.com/lukasztyrala/lukasztyrala.github.io)).
Each chart colour was checked for colour-blind safety and contrast with the
dataviz palette validator.

## Templates

| Style | Background | Use for |
|-------|------------|---------|
| `paper` *(default)* | site paper `#fbf9e7` | Charts matching the website |
| `card` | site card `#fefefe` | White pages: GitHub, slides, print |
| `navy` | site navy `#223e5d` | Dark backgrounds, social images |
| `neutral` | white `#ffffff` | Brand-free charts, or 6–8 categories |

```r
source(here::here("R", "theme_vi.R"))  # paper is active by default
vi_style("navy")                       # switch before building plots
```

`vi_style()` updates `vi_pal`, `vi_seq`, `vi_div` and `vi_ink`, which
`theme_vi()`, the scales and `save_vi()` all read. Call it before you build any
plots.

![paper](docs/styles/paper-16x9.png)
![card](docs/styles/card-16x9.png)
![navy](docs/styles/navy-16x9.png)
![neutral](docs/styles/neutral-16x9.png)

<sub>Vertical 9:16 versions:
[paper](docs/styles/paper-9x16.png) ·
[card](docs/styles/card-9x16.png) ·
[navy](docs/styles/navy-9x16.png) ·
[neutral](docs/styles/neutral-9x16.png)</sub>

To regenerate these previews, run `Rscript R/style_preview.R`.

## Website tokens → chart roles

| Website token | Hex | Chart role |
|---------------|-----|------------|
| `--paper` | `#fbf9e7` | `paper` surface; `navy` text |
| `--card` | `#fefefe` | `card` surface |
| `--ink` | `#2e2e2e` | Titles, labels, values |
| `--muted` | `#555552` | Subtitle, axis text, legend, caption |
| `--navy` | `#223e5d` | Footer text; `navy` surface; darkest sequential step |
| `--link` | `#3d7499` | Categorical slot 1 and accent, made more saturated (`#2a73a0`) |
| `--link-soft` | `#a1c0cc` | `navy` secondary text; anchors the sequential ramp |
| `--love` | `#993d46` | Categorical slot 2; diverging high pole |
| `--cream` | `#fcedcc` | Hue source for ochre (slot 3) |
| `--slate` | `hsl(216 25% 29%)` | Gridlines (15% on surface), axis rules (50%) |

The site's blues are too grey to work as chart colours (chroma 0.04–0.08,
below the 0.1 floor where a hue reads as a colour). Slot 1 keeps the link
blue's hue and lightness with chroma raised to 0.10. Teal and plum were added
in the same muted character.

## Colours

### Categorical: `vi_pal`

Use slots in order. A colour follows its entity, never its rank.

| Slot | Name | `paper` / `card` | `navy` |
|------|------|------------------|--------|
| 1 | blue | `#2a73a0` | `#51a1d5` |
| 2 | red | `#993d46` | `#d5607b` |
| 3 | ochre | `#bc7f25` | `#c6952c` |
| 4 | teal | `#20947d` | `#3ab192` |
| 5 | plum | `#7e4d8a` | `#b17ac2` |

Validation results:

| Check | `paper` / `card` | `navy` |
|-------|------------------|--------|
| All checks pass on | `#fbf9e7` and `#fefefe` | `#223e5d` |
| Worst neighbouring pair, colour-blind ΔE | 10.3 | 8.7 |
| Worst neighbouring pair, normal vision ΔE | 18.7 | 16.8 |
| Contrast with the surface | ≥ 3:1 for all five | ≥ 3:1 for all five |
| Slots 1–3 as all pairs, colour-blind ΔE | 14.1 | 11.4 |
| Slots 1–3 as all pairs, normal vision ΔE | 19.4 | 17.9 |

The pass thresholds are ΔE ≥ 8 for colour-blind vision and ≥ 15 for normal
vision. "All pairs" covers charts where any two colours can sit side by side.

- **Scatter plots, maps and small multiples:** use slots 1–3 only.
- **Bars, lines and stacks:** all five slots.
- **More than 5 categories:** fold the rest into "Other", facet, or switch to
  `vi_style("neutral")`, which has 8 slots.

### Sequential: `vi_seq`

One blue hue, running from link-soft through link to navy. Steps are
`"100"`–`"700"`.

| `paper` / `card` | 100 | 200 | 300 | 400 | 500 | 600 | 700 |
|---|---|---|---|---|---|---|---|
| hex | `#daebf7` | `#b4d2e9` | `#8cb7d7` | `#6099c1` | `#3c7ba7` | `#2b5c84` | `#223e5d` |

The full ramp is for continuous fills, such as heatmaps and choropleths. For
discrete ordered marks, start at `"300"` or darker so the lightest mark stays
visible. In `navy`, `"100"` sits nearest the dark surface and higher steps get
lighter.

### Diverging: `vi_div`

Blue ↔ red with a neutral midpoint. `paper`/`card` use `#2a73a0` ↔ `#993d46`
with `#e7e5dc` in the middle. `navy` uses `#51a1d5` ↔ `#d5607b` with `#535c66`.

### Chrome: `vi_ink`

`surface`, `text`, `secondary`, `grid`, `axis`, `muted` (de-emphasised marks),
`accent` (the highlight colour) and `footer`. Text always uses `text` or
`secondary`, never a series colour.

## Typeface

[iA Writer Quattro](https://github.com/iaolo/iA-Fonts) (SIL Open Font
License 1.1). The static files ship in
[`fonts/iA-Writer-Quattro/`](fonts/iA-Writer-Quattro/) with their licence.
The footer icons, which Quattro lacks, come from
[Noto Sans Symbols 2](https://github.com/notofonts/symbols) (SIL OFL 1.1),
bundled in [`fonts/Noto-Sans-Symbols-2/`](fonts/Noto-Sans-Symbols-2/) and
registered as `vi-symbols`.
`theme_vi.R` registers them under the alias `vi-quattro`, so charts render the
same on any machine without installing the font. Titles are bold, the footer
is italic, and geom text such as labels and annotations uses the same family
automatically.

## Text

| Element | Size (base 10 pt) | Content |
|---------|-------------------|---------|
| Title | 7 pt bold | The finding, key information only: a few words |
| Subtitle | 5.5 pt | What is plotted and the units; brief |
| Panel and facet titles | 6 pt bold | Facet strips use 6 pt; for patchwork panel titles add `theme(plot.title = element_text(size = rel(0.6)))` |
| Axis titles | 6.5 pt | Only when the subtitle doesn't already say it |
| Axis values, legend, labels | 6 pt | Geom text (labels, annotations) defaults to 6 pt too |
| Caption | 5 pt | Sources and data details: small but readable |
| Footer | 5 pt italic | Added by `save_vi()` |

`save_vi()` wraps the title, subtitle and caption to the image width, so the
same plot works in both formats. Short headers rarely need to wrap.

## Formats

`save_vi(p, file.path(out_dir, "01-name"))` writes two PNGs at 240 dpi:

| File | Size | Use |
|------|------|-----|
| `01-name-16x9.png` | 1920 × 1080 | READMEs, slides, the website |
| `01-name-9x16.png` | 1080 × 1920 | Phones, stories, vertical posts |

When a layout should differ by format, pass a function instead of a plot.
For example, stacked panels in 9:16 or thinner bars in the tall layout:

```r
p <- function(fmt) ggplot(df, aes(x, y)) +
  geom_col(width = if (fmt == "9x16") 0.3 else vi_mark$bar_width)
save_vi(p, file.path(out_dir, "02-name"))
```

## Footer

`save_vi()` draws a small footer under every PNG: a hairline rule, then
**✏︎ lukasztyrala.pl** on the left and
**❋ gh: lukasztyrala/visual-information** on the right, in 5 pt italic in
the style's footer ink. Project READMEs end with the same credit line. Use
`save_vi(..., footer = FALSE)` only for images that are embedded somewhere
that already credits the source.

`save_vi()` doesn't produce animations (gganimate) or HTML widgets (ggiraph,
plotly). For those, add `vi_footer_text()` to the caption.
