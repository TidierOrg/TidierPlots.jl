# Compute normal data ellipses

The method for calculating the ellipses follows `car::dataEllipse()` in R.

## Usage

```@docs
stat_ellipse
```

## Examples

```@setup stat_ellipse
using Main.ExampleData
```

```@example stat_ellipse
p = ggplot(faithful, @aes(waiting, eruptions, colour = string(eruptions > 3))) + geom_point()
p + stat_ellipse()
```

```@example stat_ellipse
ggplot(faithful, @aes(waiting, eruptions, colour = string(eruptions > 3))) +
    geom_point() +
    stat_ellipse(type = "norm", linetype = 2) +
    stat_ellipse(type = "t")
```

```@example stat_ellipse
ggplot(faithful, @aes(waiting, eruptions, fill = string(eruptions > 3))) + stat_ellipse(geom = "polygon")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`stat_ellipse`](https://ggplot2.tidyverse.org/reference/stat_ellipse.html)
