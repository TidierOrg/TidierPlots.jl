function handle_contour(aes_dict, args_dict, required_aes, plot_data)
    haskey(aes_dict, :z) || throw(ArgumentError(
        "$(args_dict["geom_name"]) needs the aesthetic z. For the contours of the density of points, use geom_density_2d."))
    return (aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_contour(aes(...), ...)
    geom_contour(plot::GGPlot, aes(...), ...)
    geom_contour_filled(aes(...), ...)
    geom_contour_filled(plot::GGPlot, aes(...), ...)

Show a surface with lines that connect equal values of `z`, or with a color for each range of values. The data should have
one value of `z` for every point of a grid of `x` and `y`. See [`geom_density_2d`](@ref) for the density of points.

# Required Aesthetics

- `x`
- `y`
- `z`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`, `linetype`, `linewidth`, `alpha`, `group`, and `fill` for `geom_contour_filled`

# Optional Arguments

- `bins`: the number of bands between the lines
- `binwidth`: the distance between the levels
- `breaks`: the levels, or a function that calculates them from the range of `z`
- `colormap` / `palette`: the colors of the levels, which are used unless there is a `color` (or a `fill`)
- `color` / `colour`, `fill`, `linewidth`, `linetype`, `alpha`

# Calculated variables (see [`after_stat`](@ref))

- `level`: the value of `z`, or the range of values
- `level_low`, `level_mid`, `level_high`: the range, in `geom_contour_filled`
- `nlevel`: the level, relative to the highest one
- `piece`: the number of the line, in `geom_contour`

# Examples

```julia
df = DataFrame([(x = a, y = b, z = sin(a) * cos(b)) for a in 0:0.1:5 for b in 0:0.1:5]);
p = ggplot(df, @aes(x = x, y = y, z = z))
p + geom_contour()
p + geom_contour(bins = 4, color = "black")
p + geom_contour(@aes(linewidth = after_stat(level)))
p + geom_contour_filled()
```
"""
geom_contour = geom_template("geom_contour", ["x", "y", "z"], :Lines;
    pre_function=handle_contour, post_function=compute_surface(false), grouping_aes=[:linestyle, :color])

geom_contour_filled = geom_template("geom_contour_filled", ["x", "y", "z"], :Poly;
    pre_function=handle_contour, post_function=compute_surface(true), grouping_aes=[:color],
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor, :linewidth => :strokewidth))
@doc (@doc geom_contour) geom_contour_filled
