# Quick plot

`qplot()` is a shortcut designed to be familiar if you're used to base `plot()`. It's a convenient wrapper for creating a number of different types of plots using a consistent calling scheme. It's great for allowing you to produce plots quickly, but `ggplot()` makes it easier to create complex graphics.

## Usage

```@docs
qplot
```

## Examples

```@setup qplot
using Main.ExampleData
```

```@example qplot
qplot(:mpg, :wt, data = mtcars)
```

```@example qplot
qplot(:mpg, :wt, data = mtcars, colour = :cyl)
```

Use different geoms:

```@example qplot
qplot(:mpg, :wt, data = mtcars, geom = ["path", "point"])
```

It also works with vectors:

```@example qplot
qplot(randn(100))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [qplot](https://ggplot2.tidyverse.org/reference/qplot.html)
