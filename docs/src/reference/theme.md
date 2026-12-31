# Modify components of a theme

Themes are a powerful way to customize the non-data components of your plots: i.e. titles, labels, fonts, background, gridlines, and legends. Themes can be used to give plots a consistent customized look. Modify a single plot's theme using `theme()`; see [`update_theme()`](get_theme.md) if you want modify the active theme, to affect all subsequent plots. Use the themes available in [complete themes](ggtheme.md) if you would like to use a complete theme such as `theme_bw()`.

The names have underscores instead of the dots in R: `axis_title_x` is `axis.title.x`. Attributes of a Makie axis, such as `xticklabelrotation`, can also be used.

## Usage

```@docs
TidierPlots.theme
```

## Examples

```@setup theme
using Main.ExampleData
```

```@example theme
p1 = ggplot(mtcars, @aes(wt, mpg)) + geom_point() + labs(title = "Fuel economy declines as weight increases")
p1
```

Plot:

```@example theme
p1 + theme(plot_title = element_text(size = rel(1.5)))
```

```@example theme
p1 + theme(plot_background = element_rect(fill = "green"))
```

Panels:

```@example theme
p1 + theme(panel_background = element_rect(fill = "white", colour = "grey50"))
```

```@example theme
p1 + theme(panel_border = element_rect(colour = "black", linewidth = 2))
```

```@example theme
p1 + theme(panel_grid_major = element_line(colour = "black"))
```

```@example theme
p1 + theme(panel_grid_major_y = element_blank(), panel_grid_minor_y = element_blank())
```

Axis:

```@example theme
p1 + theme(axis_line = element_line(linewidth = 6, colour = "grey80"))
```

```@example theme
p1 + theme(axis_text = element_text(colour = "blue"))
```

```@example theme
p1 + theme(axis_ticks = element_line(linewidth = 2), axis_ticks_length = 15)
```

```@example theme
p1 + theme(axis_title_y = element_text(size = rel(1.5), angle = 90))
```

Legend:

```@example theme
p2 = ggplot(mtcars, @aes(wt, mpg)) +
    geom_point(@aes(colour = string(cyl), shape = string(vs))) +
    labs(x = "Weight (1000 lbs)", y = "Fuel economy (mpg)", colour = "Cylinders", shape = "Transmission")
p2
```

Position:

```@example theme
p2 + theme(legend_position = "none")
```

```@example theme
p2 + theme(legend_position = "bottom")
```

Legend box and keys:

```@example theme
p2 + theme(legend_background = element_rect(fill = "grey95", colour = "black"), legend_key = element_rect(fill = "white", colour = "black"))
```

```@example theme
p2 + theme(legend_text = element_text(size = 10, colour = "red"), legend_title = element_text(face = "bold"))
```

Strips:

```@example theme
p3 = ggplot(mtcars, @aes(wt, mpg)) + geom_point() + facet_wrap(@vars(cyl))
p3
```

```@example theme
p3 + theme(strip_background = element_rect(colour = "black", fill = "white"))
```

```@example theme
p3 + theme(strip_text_x = element_text(colour = "white", face = "bold"), strip_background = element_rect(fill = "steelblue"))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [theme](https://ggplot2.tidyverse.org/reference/theme.html)
