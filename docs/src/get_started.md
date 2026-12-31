# Get started

```@setup get_started
using Main.ExampleData
```

TidierPlots makes graphics in the same way as [ggplot2](https://ggplot2.tidyverse.org/articles/ggplot2.html): you combine independent components. Instead of being limited to a set of charts, you can build the plot that your problem needs.

```@example get_started
ggplot(mpg, @aes(cty, hwy)) +
    geom_point(@aes(colour = displ)) +
    geom_smooth(method = "lm") +
    scale_colour_viridis_c() +
    facet_grid(rows = :year, cols = :drv) +
    coord_fixed() +
    theme_bw() +
    theme(panel_grid_minor = element_blank())
```

There are seven components, which are added together with `+`: data, mapping, layers, scales, facets, coordinates and theme. A plot needs at least data, a mapping and a layer. The others have defaults.

## Data

The data is a `DataFrame` or another table, with one row for each observation and one column for each variable. It is the first argument of `ggplot()`. Here, it is one of the [data sets](reference/data.md) of the package:

```@example get_started
using TidierPlots

mpg = mpg_data()
first(mpg, 5)
```

## Mapping

The mapping says which columns are shown by which aesthetic attributes, such as the position or the colour. There are two ways to write it. The macro `@aes` uses the names of columns like ggplot2 does:

```julia
ggplot(mpg, @aes(x = cty, y = hwy))
```

The function `aes` uses symbols, as is common in Julia:

```julia
ggplot(mpg, aes(x = :cty, y = :hwy))
```

Calculations are possible in both: `@aes(x = cty / 2)` is the same as `aes(x = :cty => (x -> x ./ 2))`. See [`aes`](@ref) for more.

## Layers

Layers show the data. Each one has a geometry, such as points or lines, a statistical transformation, which can calculate new variables, and a position adjustment. The functions `geom_*()` and `stat_*()` make them. This plot has one layer with points, and one with a trend line:

```@example get_started
ggplot(mpg, @aes(cty, hwy)) +
    geom_point() +
    geom_smooth(method = "lm")
```

## Scales

Scales translate data into aesthetic attributes, and are explained by guides: axes and legends. They set limits, breaks, labels and transformations. Their names are `scale_{aesthetic}_{type}()`. This one uses the viridis colours for `class`:

```@example get_started
ggplot(mpg, @aes(cty, hwy, colour = class)) +
    geom_point() +
    scale_colour_viridis_d()
```

## Facets

Facets show subsets of the data in small panels. [`facet_grid`](@ref) makes rows and columns, and [`facet_wrap`](@ref) uses as many rows as needed for one variable.

```@example get_started
ggplot(mpg, @aes(cty, hwy)) +
    geom_point() +
    facet_grid(rows = :year, cols = :drv)
```

## Coordinates

Coordinates interpret the position aesthetics. They are usually Cartesian, but there are also polar coordinates and map projections. [`coord_fixed`](@ref) gives units the same length on both axes:

```@example get_started
ggplot(mpg, @aes(cty, hwy)) +
    geom_point() +
    coord_fixed()
```

## Theme

The theme is everything that does not depend on the data, such as fonts, backgrounds and the place of the legend. Start with a [complete theme](reference/ggtheme.md), and change its parts with [`theme`](reference/theme.md):

```@example get_started
ggplot(mpg, @aes(cty, hwy, colour = drv)) +
    geom_point() +
    theme_minimal() +
    theme(
        legend_position = "top",
        axis_line = element_line(linewidth = 1.5),
        axis_line_x_bottom = element_line(colour = "blue"))
```

## Combining and saving

Plots can be stored, extended later, and arranged with `+`, `|` and `/`, as in the R package patchwork:

```@example get_started
p = ggplot(mpg, @aes(cty, hwy)) + geom_point()
boxes = ggplot(mpg, @aes(drv, hwy)) + geom_boxplot()
p | boxes
```

`ggsave()` writes them to a file:

```julia
ggsave("mpg.png", p)
```

To learn more, look at the [reference](reference/index.md). Most of the book [ggplot2: Elegant Graphics for Data Analysis](https://ggplot2-book.org/) applies to TidierPlots, too.
