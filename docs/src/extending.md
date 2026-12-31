# Extending TidierPlots

In R, extensions of ggplot2 are written with `ggproto`. In TidierPlots, they are ordinary functions.

```@setup extend
using TidierPlots, DataFrames
TidierPlots_set("plot_show", false)
TidierPlots_set("plot_log", false)
penguins = penguins_data()
```

## A new statistic

A statistic is a function of a `DataFrame`, which returns the `DataFrame` that is drawn. By default it gets the data of one group at a time, with the aesthetics as columns.
[`stat_template`](@ref) makes a function out of it that adds layers. This one draws the middle of each group:

```@example extend
function center(data, options)
    return DataFrame(x = sum(data.x) / nrow(data), y = sum(data.y) / nrow(data))
end
stat_center = stat_template("stat_center", center; geom = "point")

p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm, color = species))
p + geom_point(size = 5) + stat_center(size = 20)
```

Options of the calculation are named together with their defaults, and are in the second argument of the function. All other arguments belong to the geom. The result can have columns that can be used with
[`after_stat`](@ref):

```@example extend
function highest(data, options)
    rows = partialsortperm(data.y, 1:min(options[:n], nrow(data)); rev = true)
    return DataFrame(x = data.x[rows], y = data.y[rows], rank = string.(1:length(rows)))
end
stat_highest = stat_template("stat_highest", highest; options = (n = 3,))

p + geom_point(size = 5) +
    stat_highest(@aes(label = after_stat(rank)), geom = "text", n = 5, vjust = 0)
```

The new statistic also works as the `stat` of a geom, such as `geom_text(stat = stat_highest)`.

## A new geom

[`geom_template`](@ref) makes a geom from any plot of Makie. All attributes of the plot can be used as aesthetics and arguments, with the names of Makie or the ones of ggplot2:

```@example extend
geom_stairs = geom_template("geom_stairs", ["x", "y"], :Stairs; key_glyph = "path")

ggplot(economics_data(), @aes(date, unemploy)) + geom_stairs(color = "blue")
```

If a geom is a combination of others, write a function that returns a vector of layers:

```@example extend
geom_lollipop(; kwargs...) = [geom_linerange(@aes(ymin = 0, ymax = y)), geom_point(; kwargs...)]

df = DataFrame(x = ["a", "b", "c"], y = [3, 5, 2])
ggplot(df, @aes(x, y)) + geom_lollipop(size = 20)
```

## A new position

The `position` of a layer can be a function of a `DataFrame` with numbers in the columns `x` and `y` (and others such as `ymin`), which returns the `DataFrame` that is drawn:

```@example extend
swap(d) = transform(d, :y => (y -> maximum(y) .+ minimum(y) .- y) => :y)

ggplot(penguins, @aes(species, body_mass_g)) + geom_point(position = swap)
```

## Scales, coordinates and facets

These take functions, too:

- [`scale_custom`](@ref) sets the function that turns values into colors, sizes or shapes
- The `transform` of [`scale_x_continuous`](@ref) and the arguments of [`coord_transform`](@ref) can be any function that Makie knows the inverse of. See `Makie.inverse_transform`
- [`coord_map`](@ref) can use a function of longitude and latitude as its projection
- [`facet_wrap`](@ref) and [`facet_grid`](@ref) can use functions of columns, and a function as their `labeller`

## Data and plots for other types

Packages can add methods to [`fortify`](@ref), so that their types can be the data of a plot, and to [`autoplot`](@ref) and [`autolayer`](@ref autoplot) for a default plot of them.
