# Count overlapping points

This is a variant of `geom_point()` that counts the number of observations at each location, then maps the count to point area. It is useful when you have discrete data and overplotting.

## Computed variables
- `after_stat(n)`: number of observations at the position

## Usage

```@docs
geom_count
stat_sum
```

## Examples

```@setup geom_count
using Main.ExampleData
```

```@example geom_count
ggplot(mpg, @aes(x = cty, y = hwy)) + geom_point()
```

```@example geom_count
ggplot(mpg, @aes(x = cty, y = hwy)) + geom_count()
```

Best used in conjunction with `scale_size()`, which sets the smallest and largest size in pixels:

```@example geom_count
ggplot(mpg, @aes(x = cty, y = hwy)) + geom_count() + scale_size(range = [5, 30], area = true)
```

With two discrete variables:

```@example geom_count
ggplot(diamonds, @aes(x = cut, y = clarity)) + geom_count(colour = "steelblue")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_count`](https://ggplot2.tidyverse.org/reference/geom_count.html)
