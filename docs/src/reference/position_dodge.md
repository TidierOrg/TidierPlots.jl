# Dodge overlapping objects side-to-side

Dodging preserves the vertical position of an geom while adjusting the horizontal position. `position_dodge2()` works with bars and rectangles, and puts space between them.

## Usage

```@docs
position_dodge
```

## Examples

```@setup position_dodge
using Main.ExampleData
```

```@example position_dodge
ggplot(mtcars, @aes(string(cyl), fill = string(vs))) + geom_bar(position = "dodge2")
```

By default, dodging with `position_dodge2()` preserves the width of each element. You can choose to preserve the total width with:

```@example position_dodge
ggplot(mtcars, @aes(string(cyl), fill = string(vs))) + geom_bar(position = position_dodge2(preserve = "total"))
```

```@example position_dodge
ggplot(diamonds, @aes(price, fill = cut)) + geom_histogram(position = "dodge2", bins = 10)
```

Dodging things with different widths is tricky:

```@example position_dodge
df = DataFrame(x = ["a", "a", "b", "b"], y = 2:5, g = ["1", "2", "1", "2"])
p = ggplot(df, @aes(x, y, group = g)) + geom_col(position = "dodge", fill = "grey50", colour = "black")
p
```

A line range has no width:

```@example position_dodge
p + geom_linerange(@aes(ymin = y - 1, ymax = y + 1), position = "dodge", colour = "red")
```

So you must explicitly specify the width:

```@example position_dodge
p + geom_linerange(@aes(ymin = y - 1, ymax = y + 1), position = position_dodge(width = 0.9), colour = "red")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`position_dodge`](https://ggplot2.tidyverse.org/reference/position_dodge.html)
