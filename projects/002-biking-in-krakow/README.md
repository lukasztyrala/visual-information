# 002 · Biking in Kraków

Where Kraków's 20 bike counters are, and how the season, the weather and the
day of the week shape riding past them.

### Counters and years

![Riding peaks in June at 17 of 18 counters: map of Kraków with its bike routes and 20 bike counters, each linked to a small chart of average daily bikes per month on one shared scale, one line per year from 2016 to 2026, with 2026 in dark blue, each counter's highest and lowest year marked, and 2026's change on 2025](output/01-counters-by-year-16x9.png)
<sub>Vertical 9:16: [01-counters-by-year-9x16.png](output/01-counters-by-year-9x16.png)</sub>

### Weather

![Wind cuts riding almost as much as rain: daily bikes against mean daily temperature for 19 counters, with fitted lines for dry calm days, dry windy days and rain days](output/02-weather-and-traffic-16x9.png)
<sub>Vertical 9:16: [02-weather-and-traffic-9x16.png](output/02-weather-and-traffic-9x16.png)</sub>

### Day of week by season

![Weekends belong to the riverside routes: map of Kraków with 20 bike counters, each linked to a bar chart of average daily bikes Monday to Sunday in each season, in shades of blue on the same scale as the first map, with each season's drop against the busiest season](output/03-weekdays-by-season-16x9.png)
<sub>Vertical 9:16: [03-weekdays-by-season-9x16.png](output/03-weekdays-by-season-9x16.png)</sub>

## Run

```sh
Rscript projects/002-biking-in-krakow/get-data.R    # once: OSM base map (~185 MB) and IMGW weather (~21 MB)
Rscript projects/002-biking-in-krakow/clean-data.R  # tidy counts, weather and counter locations
Rscript projects/002-biking-in-krakow/analysis.R    # the charts
```

## How the sources connect

| File | Contents | Use |
|------|----------|-----|
| `sources/Liczniki - dzienne.csv` | One row per day, 2016-11-18 to 2026-11-30: 20 counter columns named after their street, and 5 weather columns | Counts; weather cross-check |
| `sources/Infrastruktura_rowerowa_ZTP.geojson` | 177 bike infrastructure points. The 17 of type `licznik rowerowy` are counters; their `nazwa` matches a counter column exactly | Counter locations |
| `sources/Ciagi_rowerowe_*` (CSV and mobile geodatabase) | 2,654 bike path segments with type and surface only: no names, and geometry stored as Esri ST_Geometry, which GDAL cannot read | Not used |
| OpenStreetMap, via `get-data.R` | City boundary, streets, rivers, railways, bike routes | Base map, 3 missing locations |
| IMGW-PIB public data, via `get-data.R` | Daily and hourly synoptic data for station Kraków-Balice (350190566) | Weather and wind |

`clean-data.R` writes `data/counts_daily.csv` (date, counter, count, status),
`data/weather_daily.csv` (temperatures, precipitation, daily mean wind, top
gust) and `data/counters.csv` (id, name, coordinates, location source,
period).

<sub>**Data:** ZTP Kraków daily bike counter file, ZTP bike infrastructure
points, IMGW-PIB synoptic data for Kraków-Balice, © OpenStreetMap contributors
(ODbL, Geofabrik Małopolskie extract). 52,782 valid counter-days.
**Packages:** ggplot2, sf, osmextract, lpSolve, dplyr, tidyr, readr,
lubridate. **Notes:** Counts are whole numbers; the counter file's weather
columns use a decimal comma ("14,2") and are parsed with a comma locale. They
are IMGW's Kraków-Balice values (identical on 98.7% of days, the rest revised
since) but stop on 2026-02-28 and have no wind, so the weather comes from IMGW
directly. Daily mean wind is the mean of the hourly 10-minute wind speeds, kept
when 18 or more hours are reported. A windy day is dry with a mean wind of
5 m/s or more: 7% of days, and few in summer (9 above 20 °C in ten years), so
each fitted line covers only the middle 80% of its own temperatures. Outages
are left out: 104 zero days, and 48 partial days. A partial day is one where a
counter falls below 25% or above 200% of its 29-day median within 3 days of a
zero or a gap, or below 5% on any day, while the other counters ride at half
their usual level or more; city-wide heavy-snow days therefore stay in.
Bora-Komorowskiego stopped on 2026-01-07. Brożka, Nawojki and Jancarza start
in Nov 2025 – Oct 2026; they are missing from the ZTP points and sit at the
middle of their street in OpenStreetMap. Jancarza (57 days) is left out of the
weather chart. Kotlarska rode about half its usual level in Aug 2026 with no
zero days; the cause (works or a partial sensor fault) is unknown, so it is
kept. Bike routes are OSM cycleways, designated bike paths and roads with cycle
lanes or tracks. The small charts sit in a grid over the map; each is assigned
to a slot by the shortest total leader length (lpSolve), then adjusted so no
leader crosses another or runs under another chart. Both maps share one layout
and one y scale (0 to 4,100 bikes a day), so the busiest and quietest counters
compare directly; Brożka and Jancarza, under 300 a day, sit near the baseline.
The 2026 change on 2025 sums the months both years have (6 or more; 10 or 11
here). The highest and lowest year compare each month with that month's
average over all years, so a year missing a month still ranks fairly; only
years with 9 or more months and counters with 3 or more such years are
marked, and the current year is not marked again. The percentage above a
season compares its average day, all days combined, with the counter's busiest
season (summer at all 19 counters with more than one season); winter rides 65–90%
below it. Seasons are meteorological: spring is Mar–May.</sub>

---

<sub>✏︎ [lukasztyrala.pl](https://lukasztyrala.pl/) ·
❋ [gh: lukasztyrala/visual-information](https://github.com/lukasztyrala/visual-information) ·
[source](https://github.com/lukasztyrala/visual-information/tree/main/projects/002-biking-in-krakow)</sub>
