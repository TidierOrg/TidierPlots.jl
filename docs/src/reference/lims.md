# Set scale limits

This is a shortcut for supplying the `limits` argument to the individual scales. Limits only zoom in: all data is used for calculations. See [`coord_cartesian()`](coord_cartesian.md).

## Usage

```@docs
lims
```

## Examples

```@setup lims
using Main.ExampleData
```

```@example lims
p = ggplot(mtcars, @aes(mpg, wt)) + geom_point()
p + xlim(15, 20)
```

With automatic lower limit:

```@example lims
p + xlim(nothing, 20)
```

Reversed:

```@example lims
p + xlim(20, 15)
```

Zoom in on both axes:

```@example lims
p + lims(x = (10, 20), y = (3, 5))
```

Set the categories that are shown:

```@example lims
ggplot(mpg, @aes(class, hwy)) + geom_boxplot() + xlim("compact", "midsize", "suv")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [lims](https://ggplot2.tidyverse.org/reference/lims.html)
