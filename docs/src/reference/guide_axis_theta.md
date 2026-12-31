# Angle axis guide

This is a specialised guide used in [`coord_radial()`](coord_radial.md) to represent the theta position scale.

## Usage

```@docs
guide_axis_theta
```

## Examples

```@setup guide_axis_theta
using Main.ExampleData
```

```@example guide_axis_theta
p = ggplot(mtcars, @aes(disp, mpg)) + geom_point() + coord_radial(start = 0.25pi, stop = 1.75pi, inner_radius = 0.25)
p
```

```@example guide_axis_theta
p + guides(theta = guide_axis_theta(angle = 0))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`guide_axis_theta`](https://ggplot2.tidyverse.org/reference/guide_axis_theta.html)
