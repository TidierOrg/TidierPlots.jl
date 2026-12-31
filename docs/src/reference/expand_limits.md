# Expand the plot limits, using data

Sometimes you may want to ensure limits include a single value, for all panels or all plots. This function is a thin wrapper around [`geom_blank()`](geom_blank.md) that makes it easy to add such values.

## Usage

```@docs
expand_limits
```

## Examples

```@setup expand_limits
using Main.ExampleData
```

```@example expand_limits
p = ggplot(mtcars, @aes(mpg, wt)) + geom_point()
p + expand_limits(x = 0)
```

```@example expand_limits
p + expand_limits(y = [1, 9])
```

```@example expand_limits
p + expand_limits(x = 0, y = 0)
```

```@example expand_limits
ggplot(mtcars, @aes(mpg, wt)) + geom_point(@aes(colour = cyl)) + expand_limits(colour = 2:2:10)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`expand_limits`](https://ggplot2.tidyverse.org/reference/expand_limits.html)
