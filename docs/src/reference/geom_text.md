# Text

Text geoms are useful for labeling plots. They can be used by themselves as scatterplots or in combination with other geoms, for example, for labeling points or for annotating the height of bars. `geom_text()` adds only text to the plot. `geom_label()` draws a rectangle behind the text, making it easier to read.

## Alignment
You can modify text alignment with the `vjust` and `hjust` aesthetics. These can either be a number between 0 (left/bottom) and 1 (right/top) or a character (`"left"`, `"middle"`, `"right"`, `"bottom"`, `"center"`, `"top"`).

## Usage

```@docs
geom_text
geom_label
```

## Examples

```@setup geom_text
using Main.ExampleData
```

```@example geom_text
cars = mtcars[1:12, :]
p = ggplot(cars, @aes(wt, mpg, label = model))
p + geom_text(size = 12)
```

Avoid overlaps by leaving out labels:

```@example geom_text
p + geom_text(size = 12, check_overlap = true)
```

Labels with background:

```@example geom_text
p + geom_label(size = 12)
```

Set aesthetics to fixed value:

```@example geom_text
p + geom_point() + geom_text(size = 12, hjust = 0, nudge_x = 0.05) + xlim(2.2, 4.2)
```

```@example geom_text
p + geom_point() + geom_text(size = 12, vjust = 0, nudge_y = 0.5)
```

```@example geom_text
p + geom_point() + geom_text(size = 12, angle = 45)
```

Add aesthetic mappings:

```@example geom_text
p + geom_text(@aes(colour = string(cyl)), size = 12)
```

```@example geom_text
p + geom_label(@aes(fill = string(cyl)), colour = "white", fontface = "bold", size = 12)
```

Labels of dodged bars need the same dodge width as the bars:

```@example geom_text
df = DataFrame(x = ["1", "1", "2", "2"], y = [1, 3, 2, 1], grp = ["a", "b", "a", "b"])
ggplot(df, @aes(x, y, group = grp)) +
    geom_col(@aes(fill = grp), position = "dodge") +
    geom_text(@aes(label = y, y = y + 0.05), position = position_dodge(width = 0.9), vjust = 0)
```

To place text in the middle of each bar in a stacked barplot, you need to set the vjust parameter of `position_stack()`:

```@example geom_text
ggplot(df, @aes(x, y, group = grp)) +
    geom_col(@aes(fill = grp)) +
    geom_text(@aes(label = y), position = position_stack(vjust = 0.5))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_text`](https://ggplot2.tidyverse.org/reference/geom_text.html)
