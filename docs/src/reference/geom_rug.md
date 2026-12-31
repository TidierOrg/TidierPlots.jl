# Rug plots in the margins

A rug plot is a compact visualisation designed to supplement a 2d display with the two 1d marginal distributions. Rug plots display individual cases so are best used with smaller datasets.

## Usage

```@docs
geom_rug
```

## Examples

```@setup geom_rug
using Main.ExampleData
```

```@example geom_rug
p = ggplot(mtcars, @aes(x = wt, y = mpg)) + geom_point()
p + geom_rug()
```

```@example geom_rug
p + geom_rug(sides = "b")  # Rug on bottom only
```

```@example geom_rug
p + geom_rug(sides = "trbl")  # All four sides
```

Increase the line length:

```@example geom_rug
p + geom_rug(length = 0.05)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_rug`](https://ggplot2.tidyverse.org/reference/geom_rug.html)
