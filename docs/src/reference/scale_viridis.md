# Viridis colour scales

The `viridis` scales provide colour maps that are perceptually uniform in both colour and black-and-white. They are also designed to be perceived by viewers with common forms of colour blindness.

## Usage

```@docs
scale_color_viridis_c
```

## Examples

```@setup scale_viridis
using Main.ExampleData
```

```@example scale_viridis
cities = ["Houston", "Fort Worth", "San Antonio", "Dallas", "Austin"]
txsamp = subset(txhousing, :city => ByRow(in(cities)))
d = ggplot(txsamp, @aes(x = sales, y = median)) + geom_point(@aes(colour = city))
d + scale_colour_viridis_d()
```

Change scale label:

```@example scale_viridis
d + scale_colour_viridis_d("City\nCenter")
```

Select palette to use:

```@example scale_viridis
d + scale_colour_viridis_d(option = "plasma")
```

```@example scale_viridis
d + scale_colour_viridis_d(option = "inferno")
```

Use `viridis_c` with continuous data, and `viridis_b` to bin it before mapping:

```@example scale_viridis
v = ggplot(faithfuld) + geom_raster(@aes(waiting, eruptions, fill = density))
v + scale_fill_viridis_c()
```

```@example scale_viridis
v + scale_fill_viridis_c(option = "plasma")
```

```@example scale_viridis
v + scale_fill_viridis_b()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_viridis`](https://ggplot2.tidyverse.org/reference/scale_viridis.html)
