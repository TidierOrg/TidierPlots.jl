# Axis guide

Axis guides are the visual representation of position scales like those created with [`scale_x_continuous()`](scale_continuous.md) and [`scale_x_discrete()`](scale_discrete.md).

## Usage

```@docs
guide_axis
```

## Examples

```@setup guide_axis
using Main.ExampleData
```

```@example guide_axis
p = ggplot(mpg, @aes(class, hwy)) + geom_boxplot()
p + guides(x = guide_axis(n_dodge = 3))
```

```@example guide_axis
p + scale_x_discrete(guide = guide_axis(angle = 45))
```

```@example guide_axis
p + scale_x_discrete(guide = guide_axis(angle = -90))
```

Ticks between the labels, and an axis line that ends at the last tick:

```@example guide_axis
ggplot(mpg, @aes(displ, hwy)) + geom_point() +
    guides(x = guide_axis(minor_ticks = true, cap = "both")) +
    theme(axis_line = element_line())
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`guide_axis`](https://ggplot2.tidyverse.org/reference/guide_axis.html)
