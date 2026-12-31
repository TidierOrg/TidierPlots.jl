# Transformed Cartesian coordinate system

`coord_transform()` is different to scale transformations in that it occurs after statistical transformation and will affect the visual appearance of geoms - there is no guarantee that straight lines will continue to be straight.

## Usage

```@docs
coord_transform
```

## Examples

```@setup coord_transform
using Main.ExampleData
```

Three ways of doing transformation in ggplot: by transforming the data,:

```@example coord_transform
ggplot(diamonds, @aes(log10(carat), log10(price))) + geom_point()
```

By transforming the scales,:

```@example coord_transform
ggplot(diamonds, @aes(carat, price)) + geom_point() + scale_x_log10() + scale_y_log10()
```

And by transforming the coordinate system:

```@example coord_transform
ggplot(diamonds, @aes(carat, price)) + geom_point() + coord_transform(x = "log10", y = "log10")
```

The difference between transforming the scales and transforming the coordinate system is that scale transformation occurs BEFORE statistics, and coordinate transformation afterwards. Coordinate transformation also changes the shape of geoms:

```@example coord_transform
d = diamonds[diamonds.carat .> 0.5, :]
ggplot(d, @aes(carat, price)) +
    geom_point() +
    geom_smooth(method = "lm") +
    scale_x_log10() + scale_y_log10()
```

```@example coord_transform
ggplot(d, @aes(carat, price)) +
    geom_point() +
    geom_smooth(method = "lm") +
    coord_transform(x = "log10", y = "log10")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`coord_transform`](https://ggplot2.tidyverse.org/reference/coord_transform.html)
