# 001 · Fuel economy of US cars, 1999 vs 2008

Demo project for this repository. It uses the `mpg` dataset that ships with
ggplot2 to show the standard project workflow: one script, shared styling,
PNG output displayed below.

- **Question:** How does highway fuel economy vary with engine size, vehicle
  class and model year?
- **Data:** `ggplot2::mpg`, a subset of the EPA fuel economy data. 234 model
  variants from 38 popular models, model years 1999 and 2008.
- **Script:** [`analysis.R`](analysis.R)
- **Packages:** ggplot2, dplyr, tidyr, forcats

## Charts

### Engine size vs highway mpg

Bigger engines go fewer miles per gallon. The Corvette breaks the pattern: it has
a big engine but a light body.

![Highway mpg vs engine displacement](output/01-engine-size-vs-highway-mpg.png)

### Highway mpg by vehicle class

Compact, subcompact and midsize cars average 27–28 mpg on the highway. SUVs
and pickups average 17–18.

![Average highway mpg by vehicle class](output/02-highway-mpg-by-class.png)

### 1999 vs 2008 by manufacturer

Most manufacturers gained a little between the two model years. Dodge, Jeep and
Volkswagen lost ground.

![Highway mpg by manufacturer, 1999 vs 2008](output/03-highway-mpg-1999-vs-2008.png)

## Run

From the repository root:

```sh
Rscript projects/001-fuel-economy/analysis.R
```

## Notes

- Averages are unweighted across model variants, not weighted by sales.
- Land Rover, Lincoln and Mercury have only one or two variants per year, so
  their changes are noisy.
- The scatter plot jitters points slightly so that identical variants don't hide
  each other.

---

<sub>Part of [visual-information](https://github.com/lukasztyrala/visual-information),
data visualization projects by [lukasztyrala.pl](https://lukasztyrala.pl/).
Source: [`projects/001-fuel-economy`](https://github.com/lukasztyrala/visual-information/tree/main/projects/001-fuel-economy).</sub>
