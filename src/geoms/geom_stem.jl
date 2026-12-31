function compute_stem(aes_dict, args_dict, required_aes, plot_data)
    baseline = pop!(args_dict, :baseline, 0)
    out = repeat(plot_data, inner=2)
    y = Vector{Float64}(out.y)
    y[1:2:end] .= baseline
    out.y = y
    return (aes_dict, args_dict, required_aes, out)
end

"""
    geom_stem(aes(...), ...)
    geom_stem(plot::GGPlot, aes(...), ...)

Draw a point for each value, and a line that connects it to the axis (a lollipop chart).

# Required Aesthetics

- `x`
- `y`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `baseline=0`: where the lines start
- `color` / `colour`, `alpha`
- `linewidth`, `linestyle` / `linetype`: of the lines
- `size`, `shape`: of the points

# Examples

```julia
df = DataFrame(x = ["a", "b", "c"], y = [3, 5, -2])
ggplot(df, @aes(x = x, y = y)) + geom_stem(size = 15)
```
"""
function geom_stem(args...; kwargs...)
    only_points, only_lines = (:size, :shape, :markersize, :marker), (:linewidth, :linestyle, :linetype, :baseline)
    aes_dict, line_args = extract_plot_aes(args, filter(k -> !(first(k) in only_points), kwargs))
    line_args["geom_name"] = "geom_stem"
    lines = build_geom(filter(p -> !(p.first in only_points), aes_dict), line_args, ["x", "y"], :LineSegments;
        post_function=compute_stem, grouping_aes=[:color, :colour])
    _, point_args = extract_plot_aes(args, filter(k -> !(first(k) in only_lines), kwargs))
    point_args = Dict{Any,Any}(point_args)
    point_args["geom_name"] = "geom_point"
    points = build_geom(filter(p -> !(p.first in only_lines), aes_dict), point_args, ["x", "y"], :Scatter;
        pre_function=handle_point_color_and_fill)
    return [lines, points]
end
geom_stem(plot::GGPlot, args...; kwargs...) = plot + geom_stem(args...; kwargs...)

"""
    geom_pointline(aes(...), ...)
    geom_pointline(plot::GGPlot, aes(...), ...)

Draw points that are connected by a line, in the order of `x`.

# Required Aesthetics

- `x`
- `y`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `color` / `colour`, `alpha`
- `linewidth`, `linestyle` / `linetype`: of the line
- `size`, `shape`: of the points

# Examples

```julia
df = DataFrame(x = [1, 2, 3, 1, 2, 3], y = [1, 3, 2, 2, 4, 5], g = ["a", "a", "a", "b", "b", "b"])
ggplot(df, @aes(x = x, y = y, color = g)) + geom_pointline(size = 15)
```
"""
geom_pointline = geom_template("geom_pointline", ["x", "y"], :ScatterLines;
    post_function=compute_sort_by_x, grouping_aes=[:color, :colour])

@testitem "geom_stem and geom_pointline" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=[3, 1, 2, 3], y=[1, -3, 2, 5], g=["a", "a", "a", "b"])
    p = ggplot(df, @aes(x = x, y = y))
    drawn(p) = TidierPlots.as_GridLayout(p).content[1][2].plots
    lines, points = drawn(p + geom_stem(baseline=-1, size=20, linewidth=3))
    @test lines.args[2] == [-1, 1, -1, -3, -1, 2, -1, 5]
    @test lines.kwargs[:linewidth] == 3
    @test points.kwargs[:markersize] == 20
    @test plot_will_render(p + geom_stem(@aes(color = g), color="red"))
    @test plot_will_render(geom_stem(p, @aes(color = g)) + coord_flip())
    @test plot_will_render(ggplot(df, @aes(x = g, y = y)) + geom_stem())

    @test only(drawn(p + geom_pointline(size=15))).args[1] == [1, 2, 3, 3]
    q = p + geom_pointline(@aes(color = g), linewidth=3)
    @test length(TidierPlots.as_GridLayout(q).content[1][2].content[1][2].plots) == 2
    @test plot_will_render(q)
end
