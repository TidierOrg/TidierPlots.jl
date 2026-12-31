# Bar charts

There are two types of bar charts: `geom_bar()` and `geom_col()`. `geom_bar()` makes the height of the bar proportional to the number of cases in each group (or, if the `weight` aesthetic is supplied, the sum of the weights). If you want the heights of the bars to represent values in the data, use `geom_col()` instead.

## Orientation
The direction comes from the aesthetics. If `geom_bar()` has `y` and no `x`, the bars are horizontal.

## Computed variables
These are calculated by `geom_bar()` and can be used with [`after_stat()`](aes_eval.md).

- `after_stat(count)`: number of rows, or the sum of `weight`
- `after_stat(prop)`: share of the group

## Usage

```@docs
geom_bar
geom_col
stat_count
```

## Examples

```@setup geom_bar
using Main.ExampleData
```

`geom_bar()` is designed to make it easy to create bar charts that show counts (or sums of weights).

```@example geom_bar
g = ggplot(mpg, @aes(x = class))
# Number of cars in each class:
g + geom_bar()
```

Total engine displacement of each class:

```@example geom_bar
g + geom_bar(@aes(weight = displ))
```

Map class to `y` instead to flip the orientation:

```@example geom_bar
ggplot(mpg) + geom_bar(@aes(y = class))
```

Bar charts are automatically stacked when multiple bars are placed at the same location. The order of the fill is designed to match the legend.

```@example geom_bar
g + geom_bar(@aes(fill = drv))
```

To show the bars next to each other, or as shares:

```@example geom_bar
g + geom_bar(@aes(fill = drv), position = "dodge")
```

```@example geom_bar
g + geom_bar(@aes(fill = drv), position = "fill")
```

To show means, or other values that are in the data, you need `geom_col()`:

```@example geom_bar
df = DataFrame(trt = ["a", "b", "c"], outcome = [2.3, 1.9, 3.2])
ggplot(df, @aes(x = trt, y = outcome)) + geom_col()
```

Values that are repeated are stacked:

```@example geom_bar
ggplot(mtcars, aes(x = :cyl => ByRow(string), y = :hp)) + geom_col()
```

Label the bars by counting in `geom_text()`, too:

```@example geom_bar
g + geom_bar(fill = "steelblue") +
    geom_text(@aes(label = after_stat(count)), stat = "count", align = (:center, :bottom))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_bar`](https://ggplot2.tidyverse.org/reference/geom_bar.html)
