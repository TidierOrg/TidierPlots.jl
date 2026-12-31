# Cartesian coordinates

The Cartesian coordinate system is the most familiar, and common, type of coordinate system. Setting limits on the coordinate system will zoom the plot (like you're looking at it with a magnifying glass), and will not change the underlying data.

In TidierPlots, the limits of scales also only zoom in. Use `oob = "censor"` in the scale to remove data outside of the limits, as ggplot2 does.

## Usage

```@docs
coord_cartesian
```

## Examples

```@setup coord_cartesian
using Main.ExampleData
```

```@example coord_cartesian
p = ggplot(mtcars, @aes(disp, wt)) + geom_point() + geom_smooth()
p
```

Setting the limits on the coordinate system performs a visual zoom. The data is unchanged, and we just view a small portion of the original plot.

```@example coord_cartesian
p + coord_cartesian(xlim = (325, 500))
```

This removes all values outside the range before the smooth is calculated:

```@example coord_cartesian
p + scale_x_continuous(limits = (325, 500), oob = "censor")
```

Limits are exact without expansion, which can also be turned off for the default limits.

```@example coord_cartesian
p + coord_cartesian(xlim = (325, 500), expand = false)
```

Using a fixed ratio: 1 y-axis unit is 100 x-axis units:

```@example coord_cartesian
p + coord_cartesian(ratio = 100)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`coord_cartesian`](https://ggplot2.tidyverse.org/reference/coord_cartesian.html)
