# Nudge points a fixed distance

`position_nudge()` is generally useful for adjusting the position of items on discrete scales by a small amount. Nudging is built in to [`geom_text()`](geom_text.md) because it's so useful for moving labels a small distance from what they're labelling.

## Usage

```@docs
position_nudge
```

## Examples

```@setup position_nudge
using Main.ExampleData
```

```@example position_nudge
df = DataFrame(x = [1, 3, 2, 5], y = ["a", "c", "d", "c"])
ggplot(df, @aes(x, y)) + geom_point() + geom_text(@aes(label = y))
```

```@example position_nudge
ggplot(df, @aes(x, y)) + geom_point() + geom_text(@aes(label = y), position = position_nudge(y = -0.15))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`position_nudge`](https://ggplot2.tidyverse.org/reference/position_nudge.html)
