# 2D contours of a 3D surface

`geom_contour()` and `geom_contour_filled()` visualise 3D surfaces in 2D. The data must contain only a single row for each unique combination of the variables mapped to the `x` and `y` aesthetics, on a regular grid. For the density of points, use [`geom_density_2d()`](geom_density_2d.md).

## Usage

```@docs
geom_contour
stat_contour
stat_contour_filled
```

## Examples

```@setup geom_contour
using Main.ExampleData
```

```@example geom_contour
v = ggplot(faithfuld, @aes(waiting, eruptions, z = density))
v + geom_contour()
```

Setting bins creates evenly spaced contours in the range of the data:

```@example geom_contour
v + geom_contour(bins = 3)
```

```@example geom_contour
v + geom_contour(bins = 5)
```

Setting binwidth does the same thing, parameterised by the distance between contours:

```@example geom_contour
v + geom_contour(binwidth = 0.01)
```

Colour the contours by their level:

```@example geom_contour
v + geom_contour(@aes(colour = after_stat(level)))
```

Filled contours:

```@example geom_contour
v + geom_contour_filled()
```

Over the data:

```@example geom_contour
v + geom_raster(@aes(fill = density)) + geom_contour(colour = "white")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_contour`](https://ggplot2.tidyverse.org/reference/geom_contour.html)
