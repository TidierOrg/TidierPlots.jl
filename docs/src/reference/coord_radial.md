# Polar coordinates

The polar coordinate system is most commonly used for pie charts, which are a stacked bar chart in polar coordinates. `coord_radial()` has extended options, such as a hole in the middle or a part of the circle.

## Usage

```@docs
coord_polar
coord_radial
```

## Examples

```@setup coord_radial
using Main.ExampleData
```

A pie chart = stacked bar chart + polar coordinates:

```@example coord_radial
pie = ggplot(mtcars, @aes(x = "", fill = string(cyl))) + geom_bar(width = 1)
pie + coord_radial(theta = "y", expand = false)
```

A coxcomb plot = bar chart + polar coordinates:

```@example coord_radial
cxc = ggplot(mtcars, @aes(x = string(cyl))) + geom_bar(width = 1, colour = "black")
cxc + coord_radial(expand = false)
```

The bullseye chart:

```@example coord_radial
pie + coord_radial(expand = false)
```

Hadley's favourite pie chart:

```@example coord_radial
df = DataFrame(variable = ["does not resemble", "resembles"], value = [20, 80])
ggplot(df, @aes(x = "", y = value, fill = variable)) +
    geom_col(width = 1) +
    scale_fill_manual(values = ["red", "yellow"]) +
    coord_radial(theta = "y", start = pi / 3, expand = false) +
    labs(title = "Pac man")
```

A partial polar plot:

```@example coord_radial
ggplot(mtcars, @aes(disp, mpg)) +
    geom_point() +
    coord_radial(start = -0.4pi, stop = 0.4pi, inner_radius = 0.3)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`coord_radial`](https://ggplot2.tidyverse.org/reference/coord_radial.html)
