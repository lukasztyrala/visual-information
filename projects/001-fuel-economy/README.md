# 001 · Fuel economy, 1999 vs 2008

Demo project: US highway fuel economy by engine size, class and maker.

### Engine size

![Bigger engine, lower mpg](output/01-engine-size-vs-highway-mpg-16x9.png)
<sub>Vertical 9:16: [01-engine-size-vs-highway-mpg-9x16.png](output/01-engine-size-vs-highway-mpg-9x16.png)</sub>

### Vehicle class

![Small cars go furthest](output/02-highway-mpg-by-class-16x9.png)
<sub>Vertical 9:16: [02-highway-mpg-by-class-9x16.png](output/02-highway-mpg-by-class-9x16.png)</sub>

### Manufacturers

![12 of 15 makers improved by 2008](output/03-highway-mpg-1999-vs-2008-16x9.png)
<sub>Vertical 9:16: [03-highway-mpg-1999-vs-2008-9x16.png](output/03-highway-mpg-1999-vs-2008-9x16.png)</sub>

## Run

```sh
Rscript projects/001-fuel-economy/analysis.R
```

<sub>**Data:** `ggplot2::mpg`, a subset of EPA fuel economy data: 234 model
variants of 38 popular models, model years 1999 and 2008. **Packages:**
ggplot2, dplyr, tidyr, forcats. **Notes:** Averages are unweighted across
model variants, not weighted by sales. Land Rover, Lincoln and Mercury have
only one or two variants per year, so their changes are noisy. Scatter points
are jittered slightly so identical variants stay visible.</sub>

---

<sub>✏︎ [lukasztyrala.pl](https://lukasztyrala.pl/) ·
❋ [gh: lukasztyrala/visual-information](https://github.com/lukasztyrala/visual-information) ·
[source](https://github.com/lukasztyrala/visual-information/tree/main/projects/001-fuel-economy)</sub>
