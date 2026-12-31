# Shortcuts for theme settings

This collection of functions serves as a shortcut for [`theme()`](theme.md) with shorter argument names. Besides the shorter arguments, it also helps in keeping theme declarations more organised.

## Usage

```@docs
theme_sub_axis
```

## Examples

```@setup subtheme
using Main.ExampleData
```

```@example subtheme
p = ggplot(mtcars, @aes(disp, mpg, colour = drat)) + geom_point() + labs(title = "Title of the plot")
# Using `theme_sub_*()` functions
red_line = element_line(colour = "red", linewidth = 3)
p +
    theme_sub_axis_x(line = red_line, ticks = red_line) +
    theme_sub_plot(title = element_text(colour = "blue")) +
    theme_sub_panel(background = element_rect(fill = "grey90")) +
    theme_sub_legend(position = "bottom")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [subtheme](https://ggplot2.tidyverse.org/reference/subtheme.html)
