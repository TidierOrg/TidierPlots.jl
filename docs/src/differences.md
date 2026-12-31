# Differences from ggplot2

The goal of this package is to let you write code that is as similar to ggplot2 code as possible. This page is for people who know ggplot2. Every topic of the [reference](reference/index.md) also links to the page of ggplot2 about it.

```@setup differences
using Main.ExampleData
```

## Syntax

| R | Julia |
|:--|:--|
| `aes(x = displ, y = hwy)` | `@aes(x = displ, y = hwy)` or `aes(x = :displ, y = :hwy)` |
| `c(1, 2, 3)` | `[1, 2, 3]` or `c(1, 2, 3)` |
| `c(a = "red", b = "blue")` | `Dict("a" => "red", "b" => "blue")` |
| `NULL`, `NA`, `TRUE` | `nothing`, `missing`, `true` |
| `factor(x, levels = ...)` | `categorical(x, levels = ...)` from CategoricalArrays.jl |
| `theme(axis.title.x = element_blank())` | `theme(axis_title_x = element_blank())` |
| `scale_x_continuous(na.value = 1)` | `scale_x_continuous(na_value = 1)` |
| `facet_grid(year ~ drv)` | `facet_grid(rows = :year, cols = :drv)` |
| `facet_wrap(~class)`, `facet_wrap(vars(cyl, drv))` | `facet_wrap(:class)`, `facet_wrap(vars(:cyl, :drv))` |
| `mpg`, `diamonds` | `mpg_data()`, `diamonds_data()` |
| `\(x) x^2` in a mapping | `:x => (x -> x .^ 2)`, which gets the whole column |

There are two forms of `aes`. With the macro `@aes`, names are columns, and the calculations are vectorized like the ones of TidierData.jl. With the function `aes`, columns are symbols, and functions are applied with `=>` as in DataFrames.jl. These three plots are the same:

```@example differences
ratio(x, y) = x ./ y

ggplot(mpg, @aes(x = displ / cyl, y = hwy)) + geom_point()
ggplot(mpg, aes(x = [:displ, :cyl] => ratio, y = :hwy)) + geom_point()
ggplot(mpg, @aes(displ / cyl, hwy)) + geom_point()
```

## Options of Makie

Layers accept the attributes of the plots of Makie that they are drawn with, such as `strokewidth` or `marker`, and `theme()` accepts the attributes of `Makie.Axis`. A plot becomes a Makie figure with `draw_ggplot()`.

## Different defaults

- Sizes and line widths are in pixels, where ggplot2 uses millimeters. `ggsave()` also uses pixels, unless you set `units`
- Discrete colours are the ones of Makie. For the ones of ggplot2, add `scale_colour_hue()` or `scale_fill_hue()`. The continuous colours are viridis
- Titles are centered. Use `theme(plot_title = element_text(hjust = 0))` for the left
- Boxes and violins are white, and densities have no fill, unless `fill` is given
- Histograms have 15 bins
- Dodged bars have the same width everywhere, as with `preserve = "single"` in ggplot2
- Limits of `xlim()`, `ylim()` and scales zoom without removing data. For the behaviour of ggplot2, use `oob = "censor"` in the scale
- `geom_step()` goes up first. Use `direction = "hv"` for the default of ggplot2
- `coord_radial()` has `stop` instead of `end`, which is a keyword in Julia
- `penguins_data()` only has the rows without missing measurements
- Arguments that do not exist are errors, and not warnings
- `geom_quantile()` with `method = "rqss"` uses an approximation

## Not available

| ggplot2 | TidierPlots |
|:--|:--|
| `sec_axis()`, `dup_axis()` | [Issue 198](https://github.com/TidierOrg/TidierPlots.jl/issues/198) |
| `guide_axis_stack()` | [Issue 264](https://github.com/TidierOrg/TidierPlots.jl/issues/264) |
| `update_geom_defaults()`, and `theme(geom = ...)` for all layers | [Issue 265](https://github.com/TidierOrg/TidierPlots.jl/issues/265) |
| Some parts of `theme()`, such as `legend_box_background` | [Issue 266](https://github.com/TidierOrg/TidierPlots.jl/issues/266). There is a warning that they do nothing |
| `label_bquote()`, `scale_size_binned_area()`, `scale_discrete_identity()`, `shrink` in facets | [Issue 267](https://github.com/TidierOrg/TidierPlots.jl/issues/267) |
| `coord_cartesian(clip = "off")` | Makie always clips at the edge of the panel |
| `map_data("world")` | There is no built-in database of maps. [`map_data`](@ref) uses any data with geometries, such as the ones of NaturalEarth.jl |
| `ggproto()` | Extensions are functions, see [Extending TidierPlots](extending.md) |
