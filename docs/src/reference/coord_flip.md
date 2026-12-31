# Cartesian coordinates with x and y flipped

In many cases, you do not need `coord_flip()` but can swap the `x` and `y` aesthetics instead.

## Usage

```@docs
coord_flip
```

## Examples

```@setup coord_flip
using Main.ExampleData
```

The preferred method of creating horizontal instead of vertical boxplots:

```@example coord_flip
ggplot(diamonds, @aes(price, cut)) + geom_boxplot()
```

Using `coord_flip()` to make the same plot:

```@example coord_flip
ggplot(diamonds, @aes(cut, price)) + geom_boxplot() + coord_flip()
```

With swapped aesthetics, the y-scale controls the left axis:

```@example coord_flip
ggplot(diamonds, @aes(y = carat)) + geom_histogram() + scale_y_reverse()
```

In line and area plots, swapped aesthetics require an explicit orientation:

```@example coord_flip
df = DataFrame(a = 1:5, b = (1:5) .^ 2)
ggplot(df, @aes(b, a)) + geom_area(orientation = "y")
```

The same plot with `coord_flip()`:

```@example coord_flip
ggplot(df, @aes(a, b)) + geom_area() + coord_flip()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`coord_flip`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
