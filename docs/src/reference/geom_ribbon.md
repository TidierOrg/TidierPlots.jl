# Ribbons and area plots

For each x value, `geom_ribbon()` displays a y interval defined by `ymin` and `ymax`. `geom_area()` is a special case of `geom_ribbon()`, where the `ymin` is fixed to 0 and `y` is used instead of `ymax`.

An area plot is the continuous analogue of a stacked bar chart (see [`geom_bar()`](geom_bar.md)), and can be used to show how composition of the whole varies over the range of x.

## Usage

```@docs
geom_ribbon
geom_area
```

## Examples

```@setup geom_ribbon
using Main.ExampleData
```

Generate data:

```@example geom_ribbon
years = 1900:1950
huron = DataFrame(year = years, level = 579 .+ 2 .* sin.(years ./ 6) .+ 0.5 .* cos.(years))
h = ggplot(huron, @aes(x = year))
h + geom_ribbon(@aes(ymin = level - 1, ymax = level + 1), fill = "grey70") +
    geom_line(@aes(y = level))
```

Areas start at zero, and are stacked:

```@example geom_ribbon
df = DataFrame(
    g = ["a", "a", "a", "b", "b", "b"],
    x = [1, 3, 5, 2, 4, 6],
    y = [2, 5, 1, 3, 6, 7]
)
a = ggplot(df, @aes(x = x, y = y, fill = g))
a + geom_area()
```

```@example geom_ribbon
a + geom_area(position = "fill")
```

```@example geom_ribbon
a + geom_area(position = "identity", alpha = 0.5)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_ribbon`](https://ggplot2.tidyverse.org/reference/geom_ribbon.html)
