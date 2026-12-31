# Scales for line width

`scale_linewidth` scales the width of lines and polygon strokes. Widths are in pixels.

## Usage

```@docs
scale_linewidth
```

## Examples

```@setup scale_linewidth
using Main.ExampleData
```

```@example scale_linewidth
p = ggplot(economics, @aes(date, unemploy, linewidth = uempmed)) + geom_line()
p
```

```@example scale_linewidth
p + scale_linewidth("Duration of\nunemployment")
```

```@example scale_linewidth
p + scale_linewidth(range = (0, 12))
```

Binning can sometimes make it easier to match the scaled data to the legend:

```@example scale_linewidth
p + scale_linewidth_binned()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_linewidth`](https://ggplot2.tidyverse.org/reference/scale_linewidth.html)
