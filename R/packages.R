# The repository's package toolkit. Never sourced: it exists so that
# renv::snapshot() keeps these packages in renv.lock even before a project
# uses them. Add a package here, renv::install() it, then renv::snapshot().

if (FALSE) {
  # Core: plotting, wrangling, export
  library(ggplot2)       # grammar of graphics
  library(dplyr)         # data wrangling
  library(tidyr)         # reshaping (pivot_longer / pivot_wider)
  library(forcats)       # factor ordering for axes and legends
  library(scales)        # axis labels: percent, comma, dollar, dates
  library(ragg)          # high-quality PNG device used by save_vi()
  library(systemfonts)   # registers the bundled iA Writer Quattro font
  library(here)          # paths from the repository root

  # ggplot extensions
  library(patchwork)     # combine plots into layouts: p1 | p2, p1 / p2
  library(ggrepel)       # labels that avoid overlapping points
  library(ggtext)        # markdown / HTML in titles, labels, text boxes
  library(ggforce)       # annotations (geom_mark_*), facet_zoom, arcs
  library(ggridges)      # ridgeline / joy plots
  library(ggbeeswarm)    # beeswarm and quasirandom point layouts
  library(gghighlight)   # highlight a subset, grey out the rest
  library(ggdist)        # distributions and uncertainty (half-eyes, intervals)
  library(geomtextpath)  # labels that follow lines and curves
  library(ggfittext)     # fit text inside bars and boxes

  # Data import and cleaning
  library(readr)         # CSV / TSV
  library(readxl)        # Excel files
  library(janitor)       # clean_names(), tabyl()
  library(lubridate)     # dates and times

  # Maps: vector data, country boundaries, OpenStreetMap
  library(sf)            # simple features; geom_sf()
  library(rnaturalearth) # country / state boundaries
  library(rnaturalearthdata)
  library(osmdata)       # query OpenStreetMap features (Overpass API)
  library(osmextract)    # download large OSM extracts (.pbf) by region
  library(maptiles)      # OSM and other raster basemap tiles
  library(terra)         # raster data (maptiles output)
  library(tidyterra)     # geom_spatraster_rgb() for basemap tiles in ggplot
  library(ggspatial)     # annotation_map_tile(), scale bars, north arrows
  library(prettymapr)    # used by ggspatial for tile maps
  library(rosm)          # tile sources for ggspatial
  library(lpSolve)       # assignment solver: place map insets near their points

  # Animation
  library(gganimate)     # animated ggplots
  library(gifski)        # GIF renderer for gganimate

  # Interactive (HTML output)
  library(ggiraph)       # interactive ggplot (tooltips, hover) as SVG/HTML
  library(plotly)        # ggplotly() conversion
  library(htmlwidgets)   # saveWidget() for HTML output
}
