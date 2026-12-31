# Get, set, and modify the active theme

The current/active theme is automatically applied to every plot you draw. Use `get_theme()` to get the current theme, and `set_theme()` to completely override it. `update_theme()` and `replace_theme()` are shorthands for changing individual elements.

A plot uses the theme that was active when `ggplot()` was called. Write `TidierPlots.set_theme()` if you also use Makie's functions with a similar name.

## Usage

```@docs
get_theme
```

## Examples

```@setup get_theme
using Main.ExampleData
```

```@example get_theme
old = set_theme(theme_bw())
p = ggplot(mtcars, @aes(mpg, wt)) + geom_point()
p
```

```@example get_theme
set_theme(old)
update_theme(panel_grid_minor = element_line(colour = "red"))
ggplot(mtcars, @aes(mpg, wt)) + geom_point()
```

```@example get_theme
set_theme(old)
ggplot(mtcars, @aes(mpg, wt)) + geom_point()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`get_theme`](https://ggplot2.tidyverse.org/reference/get_theme.html)
