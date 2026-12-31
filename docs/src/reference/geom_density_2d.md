# Contours of a 2D density estimate

Perform a 2D kernel density estimation and display the results with contours. This can be useful for dealing with overplotting. This is a 2D version of [`geom_density()`](geom_density.md). `geom_density_2d()` draws contour lines, and `geom_density_2d_filled()` draws filled contour bands.

## Usage

```@docs
geom_density_2d
stat_density_2d
stat_density_2d_filled
```

## Examples

```@setup geom_density_2d
using Main.ExampleData
```

```@example geom_density_2d
m = ggplot(faithful, @aes(x = eruptions, y = waiting)) + geom_point() + xlim(0.5, 6) + ylim(40, 110)
# contour lines
m + geom_density_2d()
```

Contour bands:

```@example geom_density_2d
m + geom_density_2d_filled(alpha = 0.5)
```

Contour bands and contour lines:

```@example geom_density_2d
m + geom_density_2d_filled(alpha = 0.5) + geom_density_2d(linewidth = 1, colour = "black")
```

```@example geom_density_2d
dsmall = diamonds[1:54:end, :]
d = ggplot(dsmall, @aes(x, y))
# If you map an aesthetic to a categorical variable, you will get a set of contours for each value of that variable
d + geom_density_2d(@aes(colour = cut))
```

If we turn contouring off, we can use other geoms, such as tiles:

```@example geom_density_2d
ggplot(faithful, @aes(x = eruptions, y = waiting)) +
    stat_density_2d(@aes(fill = after_stat(density)), geom = "raster", contour = false) +
    scale_fill_viridis_c()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_density_2d`](https://ggplot2.tidyverse.org/reference/geom_density_2d.html)
