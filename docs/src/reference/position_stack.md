# Stack overlapping objects on top of each another

`position_stack()` stacks bars on top of each other; `position_fill()` stacks bars and standardises each stack to have constant height.

## Usage

```@docs
position_stack
```

## Examples

```@setup position_stack
using Main.ExampleData
```

Stacking and filling. Bar plots are stacked by default.

```@example position_stack
ggplot(mtcars, @aes(string(cyl), fill = string(vs))) + geom_bar()
```

```@example position_stack
ggplot(mtcars, @aes(string(cyl), fill = string(vs))) + geom_bar(position = "fill")
```

```@example position_stack
ggplot(diamonds, @aes(price, fill = cut)) + geom_histogram(binwidth = 500)
```

Stacking is also useful for time series:

```@example position_stack
series = DataFrame(time = repeat(1:4, 4), type = repeat(["a", "b", "c", "d"], inner = 4), value = rand(10:100, 16))
ggplot(series, @aes(time, value)) + geom_area(@aes(fill = type))
```

Stacking order: reverse the order of the groups:

```@example position_stack
ggplot(series, @aes(time, value)) + geom_area(@aes(fill = type), position = position_stack(reverse = true))
```

Stacking is also useful for text and lines:

```@example position_stack
ggplot(series, @aes(time, value, group = type)) +
    geom_line(@aes(colour = type), position = "stack") +
    geom_text(@aes(label = type), position = "stack")
```

Negative values are stacked separately below 0:

```@example position_stack
df = DataFrame(x = ["a", "a", "b", "b"], y = [1, -2, 3, 1], g = ["1", "2", "1", "2"])
ggplot(df, @aes(x, y, fill = g)) + geom_col()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`position_stack`](https://ggplot2.tidyverse.org/reference/position_stack.html)
