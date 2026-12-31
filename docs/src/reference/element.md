# Theme elements

In conjunction with the [theme](theme.md) system, the `element_` functions specify the display of how non-data components of the plot are drawn.

- `element_blank()`: draws nothing, and assigns no space
- `element_rect()`: borders and backgrounds
- `element_line()`: lines
- `element_text()`: text
- `element_geom()`: settings for layers, for `from_theme()`

## Usage

```@docs
element_text
rel
margin
```

## Examples

```@setup element
using Main.ExampleData
```

```@example element
plot = ggplot(mpg, @aes(displ, hwy)) + geom_point()
plot + theme(panel_background = element_blank(), axis_text = element_blank())
```

```@example element
plot + theme(axis_text = element_text(colour = "red", size = rel(1.5)))
```

```@example element
plot + theme(axis_line = element_line(linetype = "dashed", linewidth = 2))
```

```@example element
plot + theme(
    panel_background = element_rect(fill = "white"),
    plot_margin = margin(t = 20, r = 20, b = 20, l = 60),
    plot_background = element_rect(fill = "grey90", colour = "black", linewidth = 3))
```

Settings for the layers, which `from_theme()` reads. Unlike in ggplot2, other layers stay as they are.

```@example element
ggplot(mpg, @aes(displ, hwy)) +
    geom_point(@aes(colour = from_theme(ink), size = from_theme(pointsize))) +
    theme(geom = element_geom(ink = "red", pointsize = 15))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [element](https://ggplot2.tidyverse.org/reference/element.html)
