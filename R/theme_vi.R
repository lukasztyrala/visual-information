# Shared visual style for every project in this repository.
#
# Source it at the top of a project script:
#   source(here::here("R", "theme_vi.R"))
#   vi_style("paper")   # optional: "paper" (default), "card", "navy", "neutral"
#
# Provides
#   tokens   vi_pal (categorical), vi_seq (sequential), vi_div (diverging),
#            vi_ink (surface + text + chrome), vi_mark (mark sizes), vi_font
#   theme    theme_vi(): also sets ggplot's default palettes and geom font/colours
#   scales   scale_colour_vi(), scale_fill_vi(), *_vi_seq(), scale_fill_vi_div()
#   export   save_vi(): 16:9 + 9:16 ragg PNGs with the repository footer
#
# Colour tokens come from lukasztyrala.pl (src/styles/main.css): paper, ink,
# muted, navy, link, link-soft, love, slate. Chart colours keep each token's hue,
# with chroma raised where needed so they pass colour-blind checks
# (dataviz validate_palette.js). See STYLE.md for the full list and results.

# ---- Font -------------------------------------------------------------------

# iA Writer Quattro S (SIL OFL 1.1) ships in fonts/, so charts render the same
# on any machine without installing the font. It is registered under a private
# alias because a system copy (if any) may lack some of the four styles.
vi_font <- "vi-quattro"

# Noto Sans Symbols 2 (SIL OFL 1.1) supplies the footer icons (✏︎ ❋), which
# Quattro doesn't have.
vi_font_symbols <- "vi-symbols"

local({
  dir <- here::here("fonts", "iA-Writer-Quattro")
  registered <- systemfonts::registry_fonts()$family
  if (!vi_font %in% registered) {
    systemfonts::register_font(
      name       = vi_font,
      plain      = file.path(dir, "iAWriterQuattroS-Regular.ttf"),
      bold       = file.path(dir, "iAWriterQuattroS-Bold.ttf"),
      italic     = file.path(dir, "iAWriterQuattroS-Italic.ttf"),
      bolditalic = file.path(dir, "iAWriterQuattroS-BoldItalic.ttf")
    )
  }
  if (!vi_font_symbols %in% registered) {
    systemfonts::register_font(
      name  = vi_font_symbols,
      plain = here::here("fonts", "Noto-Sans-Symbols-2", "NotoSansSymbols2-Regular.ttf")
    )
  }
})

# ---- Footer -----------------------------------------------------------------

vi_footer <- list(
  site = c(icon = "\u270F\uFE0E", text = "lukasztyrala.pl"),
  repo = c(icon = "\u274B", text = "gh: lukasztyrala/visual-information")
)

# One-line version for outputs save_vi() doesn't draw (animations, HTML widgets):
# add it to the caption, e.g. labs(caption = paste(source_note, vi_footer_text(), sep = "\n"))
vi_footer_text <- function() {
  paste(vapply(vi_footer, paste, character(1), collapse = " "), collapse = "  ·  ")
}

# ---- Styles -----------------------------------------------------------------

# Blue ramp from the site's link-soft -> link -> navy, one hue (H ~240-252).
# Light end recedes to the surface: for discrete ordered marks start at "300".
.vi_seq_blue <- c(
  "100" = "#daebf7", "200" = "#b4d2e9", "300" = "#8cb7d7", "400" = "#6099c1",
  "500" = "#3c7ba7", "600" = "#2b5c84", "700" = "#223e5d"
)

vi_styles <- list()

# paper: the website look. Warm paper background, ink text, muted secondary.
vi_styles$paper <- list(
  ink = list(
    surface   = "#fbf9e7",  # --paper
    text      = "#2e2e2e",  # --ink
    secondary = "#555552",  # --muted
    grid      = "#deded2",  # --slate at 15% on paper
    axis      = "#99a0a2",  # --slate at 50% on paper
    muted     = "#c6c4bc",  # de-emphasised marks
    accent    = "#2a73a0",  # emphasis colour (link blue)
    footer    = "#223e5d"   # --navy, like the site's footer links
  ),
  pal = c(
    blue  = "#2a73a0",  # --link, more saturated
    red   = "#993d46",  # --love
    ochre = "#bc7f25",  # from --cream's hue, deepened
    teal  = "#20947d",
    plum  = "#7e4d8a"
  ),
  seq = .vi_seq_blue,
  div = c(low = "#2a73a0", mid = "#e7e5dc", high = "#993d46")
)

# card: same colours on the site's near-white card. Best for GitHub READMEs
# and slides with white backgrounds.
vi_styles$card <- vi_styles$paper
vi_styles$card$ink[c("surface", "grid", "axis")] <- list("#fefefe", "#e0e2e6", "#9ba2ad")

# navy: dark variant, navy background with paper text (like the site's active
# nav item). Every colour is re-stepped and validated on the navy surface.
vi_styles$navy <- list(
  ink = list(
    surface   = "#223e5d",  # --navy
    text      = "#fbf9e7",  # --paper
    secondary = "#a1c0cc",  # --link-soft
    grid      = "#435a72",  # paper at 15% on navy
    axis      = "#798994",  # paper at 40% on navy
    muted     = "#677380",
    accent    = "#51a1d5",
    footer    = "#a1c0cc"
  ),
  pal = c(blue = "#51a1d5", red = "#d5607b", ochre = "#c6952c", teal = "#3ab192", plum = "#b17ac2"),
  # On a dark surface "more" is lighter: "100" sits nearest the surface.
  seq = c("100" = "#2b5c84", "200" = "#3c7ba7", "300" = "#6099c1", "400" = "#8cb7d7",
          "500" = "#b4d2e9", "600" = "#daebf7", "700" = "#f2f7fb"),
  div = c(low = "#51a1d5", mid = "#535c66", high = "#d5607b")
)

# neutral: brand-free white style with an 8-colour palette, for charts that
# need more than 5 categories.
vi_styles$neutral <- list(
  ink = list(
    surface = "#ffffff", text = "#191919", secondary = "#666666", grid = "#e7e7e7",
    axis = "#c2c2c2", muted = "#c2c2c2", accent = "#257de0", footer = "#666666"
  ),
  pal = c(blue = "#257de0", orange = "#f47230", aqua = "#00b894", yellow = "#f2a600",
          magenta = "#ee7fac", green = "#008a17", violet = "#6a4ce2", red = "#ec4647"),
  seq = c("100" = "#cce3fd", "200" = "#9dc8f7", "300" = "#6aabf1", "400" = "#338ced",
          "500" = "#2370cd", "600" = "#1757ac", "700" = "#0e3d7e"),
  div = c(low = "#257de0", mid = "#efefef", high = "#ec4647")
)

# Mark sizes (ggplot units, tuned for save_vi() defaults). Same for every style.
vi_mark <- list(
  line      = 0.55,  # data line, ~2px on screen
  hairline  = 0.25,  # gridlines, connectors
  reference = 0.4,   # dashed reference line
  point     = 2.6,   # marker diameter, >= 8px on screen
  ring      = 0.6,   # surface-coloured ring around markers (use shape = 21)
  bar_width = 0.45   # keeps bars thin; leftover band space is air
)

# Switch the active style. Updates vi_pal, vi_seq, vi_div and vi_ink, which
# theme_vi(), the scales and save_vi() all read.
.vi_env <- environment()
vi_style <- function(name = c("paper", "card", "navy", "neutral")) {
  name <- match.arg(name)
  s <- vi_styles[[name]]
  assign("vi_style_name", name, envir = .vi_env)
  assign("vi_ink", s$ink, envir = .vi_env)
  assign("vi_pal", s$pal, envir = .vi_env)
  assign("vi_seq", s$seq, envir = .vi_env)
  assign("vi_div", s$div, envir = .vi_env)
  invisible(name)
}
vi_style("paper")

# ---- Theme ------------------------------------------------------------------

theme_vi <- function(base_size = 10, base_family = vi_font, grid = c("y", "x", "both", "none")) {
  grid <- match.arg(grid)
  hair <- ggplot2::element_line(colour = vi_ink$grid, linewidth = vi_mark$hairline)
  blank <- ggplot2::element_blank()

  ggplot2::theme_minimal(
    base_size = base_size, base_family = base_family,
    ink = vi_ink$text, paper = vi_ink$surface, accent = vi_ink$accent
  ) +
    ggplot2::theme(
      # Geoms (text labels, points, lines) default to the style's font and inks.
      geom = ggplot2::element_geom(
        ink = vi_ink$text, paper = vi_ink$surface, accent = vi_ink$accent,
        family = base_family, fontsize = base_size * 0.6
      ),
      # Unscaled colour/fill mappings use the style's palettes automatically.
      palette.colour.discrete   = unname(vi_pal),
      palette.fill.discrete     = unname(vi_pal),
      palette.colour.continuous = unname(vi_seq),
      palette.fill.continuous   = unname(vi_seq),

      plot.background    = ggplot2::element_rect(fill = vi_ink$surface, colour = NA),
      panel.background   = ggplot2::element_rect(fill = vi_ink$surface, colour = NA),
      text               = ggplot2::element_text(colour = vi_ink$text),
      # save_vi() wraps title, subtitle and caption to the image width.
      plot.title         = ggplot2::element_text(size = ggplot2::rel(0.7), face = "bold",
                                                 lineheight = 1.1,
                                                 margin = ggplot2::margin(b = 2)),
      plot.subtitle      = ggplot2::element_text(colour = vi_ink$secondary,
                                                 size = ggplot2::rel(0.55),
                                                 lineheight = 1.2,
                                                 margin = ggplot2::margin(b = 5)),
      # Sources and data details: small but readable.
      plot.caption       = ggplot2::element_text(colour = vi_ink$secondary,
                                                 size = ggplot2::rel(0.5), hjust = 0,
                                                 lineheight = 1.25,
                                                 margin = ggplot2::margin(t = 6)),
      plot.title.position   = "plot",
      plot.caption.position = "plot",
      # values and labels 6 pt, axis titles 6.5 pt: below the 7 pt title
      axis.text          = ggplot2::element_text(colour = vi_ink$secondary,
                                                 size = ggplot2::rel(0.6)),
      axis.title         = ggplot2::element_text(colour = vi_ink$secondary,
                                                 size = ggplot2::rel(0.65)),
      axis.ticks         = blank,
      panel.grid.minor   = blank,
      panel.grid.major.x = if (grid %in% c("x", "both")) hair else blank,
      panel.grid.major.y = if (grid %in% c("y", "both")) hair else blank,
      strip.text         = ggplot2::element_text(colour = vi_ink$text, face = "bold",
                                                 size = ggplot2::rel(0.6), hjust = 0),
      legend.position    = "top",
      legend.justification = "left",
      legend.location    = "plot",
      legend.title       = ggplot2::element_text(colour = vi_ink$secondary,
                                                 size = ggplot2::rel(0.6)),
      legend.text        = ggplot2::element_text(colour = vi_ink$secondary,
                                                 size = ggplot2::rel(0.6)),
      legend.margin      = ggplot2::margin(0, 0, 0, 0),
      plot.margin        = ggplot2::margin(10, 20, 6, 16)
    )
}

# Maps (geom_sf, basemap tiles): no axes, no graticule. With OpenStreetMap data
# or tiles, credit "© OpenStreetMap contributors" in the caption.
theme_vi_map <- function(base_size = 10, base_family = vi_font) {
  theme_vi(base_size = base_size, base_family = base_family, grid = "none") +
    ggplot2::theme(
      axis.text  = ggplot2::element_blank(),
      axis.title = ggplot2::element_blank(),
      panel.grid = ggplot2::element_blank()
    )
}

# ---- Scales -----------------------------------------------------------------

# Categorical colour in fixed slot order. Errors if there are more levels than
# slots: fold the tail into "Other", facet, or use vi_style("neutral") (8 slots).
scale_colour_vi <- function(...) ggplot2::scale_colour_manual(values = unname(vi_pal), ...)
scale_fill_vi   <- function(...) ggplot2::scale_fill_manual(values = unname(vi_pal), ...)
scale_color_vi  <- scale_colour_vi

# Sequential (magnitude) and diverging (polarity) continuous scales.
scale_fill_vi_seq   <- function(...) ggplot2::scale_fill_gradientn(colours = unname(vi_seq), ...)
scale_colour_vi_seq <- function(...) ggplot2::scale_colour_gradientn(colours = unname(vi_seq), ...)
scale_fill_vi_div <- function(midpoint = 0, ...) {
  ggplot2::scale_fill_gradient2(low = vi_div[["low"]], mid = vi_div[["mid"]],
                                high = vi_div[["high"]], midpoint = midpoint, ...)
}
scale_colour_vi_div <- function(midpoint = 0, ...) {
  ggplot2::scale_colour_gradient2(low = vi_div[["low"]], mid = vi_div[["mid"]],
                                  high = vi_div[["high"]], midpoint = midpoint, ...)
}

# ---- Export -----------------------------------------------------------------

# Every chart is rendered in both formats: 1920 x 1080 (16:9) and 1080 x 1920
# (9:16). At 240 dpi, 1920 px = 8 in, so text sizes match an 8 in wide chart.
vi_formats <- list(
  "16x9" = c(width = 1920, height = 1080),
  "9x16" = c(width = 1080, height = 1920)
)
vi_dpi <- 240
vi_footer_height <- 0.18  # inches, below the plot

# Greedy word wrap measured with the chart font, so text never runs off the image.
.vi_wrap <- function(text, size, bold = FALSE, max_pt) {
  if (!is.character(text) || length(text) != 1 || !nzchar(text)) return(text)
  wrap_par <- function(par) {
    words <- strsplit(par, " ", fixed = TRUE)[[1]]
    lines <- character()
    cur <- ""
    for (w in words) {
      cand <- if (nzchar(cur)) paste(cur, w) else w
      # measured at 720 dpi: at 72 dpi glyph advances round and run short
      wd <- systemfonts::string_width(cand, family = vi_font, size = size, res = 720,
                                      weight = if (bold) "bold" else "normal") / 10
      if (nzchar(cur) && wd > max_pt) {
        lines <- c(lines, cur)
        cur <- w
      } else {
        cur <- cand
      }
    }
    paste(c(lines, cur), collapse = "\n")
  }
  pars <- strsplit(text, "\n", fixed = TRUE)[[1]]
  paste(vapply(pars, wrap_par, character(1)), collapse = "\n")
}

# Wraps title, subtitle and caption of a ggplot or patchwork to max_pt.
.vi_wrap_labels <- function(plot, max_pt) {
  # A patchwork's title, subtitle and caption use the plot_annotation() theme.
  src <- if (inherits(plot, "patchwork")) plot$patches$annotation$theme else plot$theme
  th <- if (length(src)) {
    tryCatch(ggplot2::complete_theme(src), error = function(e) theme_vi())
  } else {
    theme_vi()
  }
  size_of <- function(el, fallback) {
    v <- tryCatch(ggplot2::calc_element(el, th)$size, error = function(e) NULL)
    if (is.numeric(v)) v else fallback
  }
  spec <- list(
    title    = list(size = size_of("plot.title", 7), bold = TRUE),
    subtitle = list(size = size_of("plot.subtitle", 5.5), bold = FALSE),
    caption  = list(size = size_of("plot.caption", 5), bold = FALSE)
  )
  if (inherits(plot, "patchwork")) {
    for (k in names(spec)) {
      plot$patches$annotation[[k]] <- .vi_wrap(plot$patches$annotation[[k]],
                                               spec[[k]]$size, spec[[k]]$bold, max_pt)
    }
    return(plot)
  }
  labs_now <- ggplot2::get_labs(plot)
  new <- list()
  for (k in names(spec)) {
    if (is.character(labs_now[[k]])) {
      new[[k]] <- .vi_wrap(labs_now[[k]], spec[[k]]$size, spec[[k]]$bold, max_pt)
    }
  }
  if (length(new)) plot <- plot + do.call(ggplot2::labs, new)
  plot
}

# Draws the footer band: a hairline rule, then ✏︎ website on the left and
# ❋ repository on the right, small, in the style's footer ink.
.vi_draw_footer <- function(left = 16, right = 20, size = 5) {
  pad_l <- grid::unit(left, "pt")
  pad_r <- grid::unit(1, "npc") - grid::unit(right, "pt")
  gap <- grid::unit(size * 0.45, "pt")
  gp_text <- grid::gpar(fontfamily = vi_font, fontface = "italic", fontsize = size,
                        col = vi_ink$footer)
  gp_icon <- grid::gpar(fontfamily = vi_font_symbols, fontsize = size, col = vi_ink$footer)
  icon <- function(x) gsub("\uFE0E", "", x, fixed = TRUE)

  grid::grid.segments(x0 = pad_l, x1 = pad_r, y0 = grid::unit(1, "npc"),
                      y1 = grid::unit(1, "npc"),
                      gp = grid::gpar(col = vi_ink$grid, lwd = 0.75))

  site_icon <- grid::textGrob(icon(vi_footer$site[["icon"]]), x = pad_l, y = 0.5,
                              just = "left", gp = gp_icon)
  grid::grid.draw(site_icon)
  grid::grid.text(vi_footer$site[["text"]], x = pad_l + grid::grobWidth(site_icon) + gap,
                  y = 0.5, just = "left", gp = gp_text)

  repo_text <- grid::textGrob(vi_footer$repo[["text"]], x = pad_r, y = 0.5,
                              just = "right", gp = gp_text)
  grid::grid.draw(repo_text)
  grid::grid.text(icon(vi_footer$repo[["icon"]]), x = pad_r - grid::grobWidth(repo_text) - gap,
                  y = 0.5, just = "right", gp = gp_icon)
}

.vi_render <- function(plot, file, width_in, height_in, dpi, footer) {
  ragg::agg_png(file, width = width_in, height = height_in, units = "in", res = dpi,
                background = vi_ink$surface)
  on.exit(grDevices::dev.off(), add = TRUE)
  if (!footer) {
    print(plot)
    return(invisible(file))
  }
  grid::grid.newpage()
  grid::pushViewport(grid::viewport(layout = grid::grid.layout(
    2, 1, heights = grid::unit.c(grid::unit(1, "null"), grid::unit(vi_footer_height, "in"))
  )))
  print(plot, vp = grid::viewport(layout.pos.row = 1, layout.pos.col = 1), newpage = FALSE)
  grid::pushViewport(grid::viewport(layout.pos.row = 2, layout.pos.col = 1))
  .vi_draw_footer()
  invisible(file)
}

# Saves a chart as ragg PNGs with the repository footer, once per format:
#   save_vi(p, file.path(out_dir, "01-name"))
#   -> 01-name-16x9.png (1920 x 1080) and 01-name-9x16.png (1080 x 1920)
# `plot` is a ggplot or patchwork object, or a function(fmt) returning one, for
# layouts that differ by format (fmt is "16x9" or "9x16"). Title, subtitle and
# caption are wrapped to the image width automatically.
save_vi <- function(plot, path, formats = names(vi_formats), dpi = vi_dpi, footer = TRUE) {
  stem <- sub("\\.png$", "", path)
  dir.create(dirname(stem), recursive = TRUE, showWarnings = FALSE)
  files <- character()
  for (fmt in formats) {
    px <- vi_formats[[fmt]]
    p <- if (is.function(plot)) plot(fmt) else plot
    p <- .vi_wrap_labels(p, max_pt = px[["width"]] / dpi * 72 - 40)
    file <- paste0(stem, "-", fmt, ".png")
    .vi_render(p, file, px[["width"]] / dpi, px[["height"]] / dpi, dpi, footer)
    message("Saved ", file)
    files <- c(files, file)
  }
  invisible(files)
}
