"""
    geom_crossbar(aes(...), ...)
    geom_crossbar(plot::GGPlot, aes(...), ...)

Draw a box from `ymin` to `ymax`, with a line at `y`.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column

# Required Aesthetics

- `x`, `y`, `ymin` and `ymax`, or `x`, `y`, `xmin` and `xmax` for a horizontal range

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`
- `fill`

# Optional Arguments

- `width`: width of the box in data units. The default is 90% of the distance between positions
- `linewidth=1`: the middle line is 2.5 times as wide
- `position`: "identity" (default) or "dodge"
- `color` / `colour`, `fill`, `alpha`

# Examples

```julia
df = DataFrame(x = ["a", "b"], y = [2, 3], lo = [1, 2.5], hi = [4, 5])
ggplot(df, @aes(x = x, y = y, ymin = lo, ymax = hi)) + geom_crossbar(width = 0.5)
```
"""
function geom_crossbar(args...; kwargs...)
    aes_dict, args_dict = extract_plot_aes(args, kwargs)
    args_dict["geom_name"] = "geom_crossbar"
    linewidth = pop!(args_dict, "linewidth", 1)

    box_args = copy(args_dict)
    box_args["strokewidth"] = linewidth
    get!(box_args, "strokecolor", get(args_dict, "color", get(args_dict, "colour", "black")))
    delete!(box_args, "color")
    delete!(box_args, "colour")
    # only the box is filled, and it has no fill unless there is one to show
    box_args["default_fill"] = RGBA(0, 0, 0, 0)
    box = build_geom(copy(aes_dict), box_args, ["x", "y", "ymin", "ymax"], :Poly;
        special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor),
        post_function=compute_crossbar_box, grouping_aes=[:color, :strokecolor])

    line_args = Dict{Any,Any}(k => v for (k, v) in args_dict if k != "fill")
    line_args["linewidth"] = 2.5 * linewidth
    line_args["geom_name"] = "geom_crossbar_middle"
    middle = build_geom(copy(aes_dict), line_args, ["x", "y", "ymin", "ymax"], :LineSegments;
        pre_function=handle_crossbar_middle, post_function=compute_crossbar_middle, grouping_aes=[:color, :colour])
    return [box, middle]
end

function geom_crossbar(plot::GGPlot, args...; kwargs...)
    return plot + geom_crossbar(args...; kwargs...)
end

function handle_crossbar_middle(aes_dict, args_dict, required_aes, plot_data)
    # the fill still decides which boxes are side by side
    if haskey(aes_dict, :fill)
        fill_aes = pop!(aes_dict, :fill)
        haskey(aes_dict, :group) || (aes_dict[:group] = fill_aes)
    end
    return (aes_dict, args_dict, required_aes, plot_data)
end

@testitem "geom_crossbar" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=["a", "a", "b", "b"], g=["u", "v", "u", "v"], y=[2.0, 3, 4, 3], lo=[1.0, 2.5, 3, 2], hi=[4.0, 5, 6, 4])
    p = ggplot(df, aes(x=:x, y=:y, ymin=:lo, ymax=:hi))
    @test plot_will_render(p + geom_crossbar(width=0.5, linewidth=2, color="red", fill="white"))
    @test plot_will_render(geom_crossbar(p, aes(color=:g)))
    dodged = p + geom_crossbar(aes(fill=:g), position="dodge")
    spec = TidierPlots.as_GridLayout(dodged).content[1][2].content[1][2]
    @test length(spec.plots) == 4 # a box and a middle line for each of the two groups
    # the middle lines are inside the boxes
    boxes = [r for s in spec.plots if s.type == :Poly for r in s.args[1]]
    @test sort([r.origin[1] for r in boxes]) ≈ [0.55, 1.0, 1.55, 2.0] atol = 1e-4
    @test plot_will_render(p + geom_crossbar() + facet_wrap(:g))
end
