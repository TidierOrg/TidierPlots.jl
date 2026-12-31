"""
    geom_rug(aes(...), ...)
    geom_rug(plot::GGPlot, aes(...), ...)

Show the position of each value with a short line at the edge of the plot.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.VLines and Makie.HLines)

# Optional Aesthetics (see [`aes`](@ref))

- `x`, `y` (at least one)
- `color` / `colour`

# Optional Arguments

- `sides="bl"`: the sides to draw on. Any of `t`, `r`, `b` and `l`
- `length=0.03`: length of the lines, as a fraction of the size of the plot
- `outside=false`: draw the lines outside of the panel, over the ticks. Their length is then a fraction of 400 pixels. Not for `coord_polar`
- `linewidth`
- `alpha`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point() + geom_rug()
```
"""
function geom_rug(args...; kwargs...)
    aes_dict, args_dict = extract_plot_aes(args, kwargs)
    args_dict["geom_name"] = "geom_rug"
    sides = string(pop!(args_dict, "sides", "bl"))
    len = pop!(args_dict, "length", 0.03)
    outside = pop!(args_dict, "outside", false)
    all(in("trbl"), sides) || throw(ArgumentError("sides should only contain the letters t, r, b and l, not \"$sides\""))
    get!(args_dict, "linewidth", 1)

    # which axis, where the line starts and ends, and the names Makie uses for that
    lines = Dict('b' => ("x", :VLines, 0, len, :ymin, :ymax), 't' => ("x", :VLines, 1 - len, 1, :ymin, :ymax),
        'l' => ("y", :HLines, 0, len, :xmin, :xmax), 'r' => ("y", :HLines, 1 - len, 1, :xmin, :xmax))
    geoms = Geom[]
    for side in unique(sides)
        axis, visual, from, to, lo, hi = lines[side]
        more = outside ? Dict("outside" => (side, len), "optional" => true) :
               Dict("makie_options" => Dict{Symbol,Any}(lo => from, hi => to), "optional" => true)
        push!(geoms, build_geom(copy(aes_dict), merge(args_dict, more),
            [axis], visual; pre_function=handle_rug, grouping_aes=[:color, :colour]))
    end
    return geoms
end

function geom_rug(plot::GGPlot, args...; kwargs...)
    return plot + geom_rug(args...; kwargs...)
end

function handle_rug(aes_dict, args_dict, required_aes, plot_data)
    other = required_aes[1] == "x" ? :y : :x
    # nothing is drawn on a side without a variable
    haskey(aes_dict, Symbol(required_aes[1])) || (plot_data = plot_data[1:0, :])
    keep = Dict{Symbol,Pair}(k => v for (k, v) in aes_dict if k != other)
    return (keep, args_dict, required_aes, plot_data)
end

@testitem "geom_rug" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point()
    @test length(geom_rug()) == 2
    @test length(geom_rug(sides="trbl")) == 4
    @test_throws ArgumentError geom_rug(sides="x")
    @test plot_will_render(p + geom_rug())
    @test plot_will_render(p + geom_rug(@aes(color = species), sides="tr", length=0.1, alpha=0.5))
    @test plot_will_render(p + geom_rug(sides="trbl") + coord_flip())
    @test plot_will_render(p + geom_rug(@aes(color = species), sides="trbl", outside=true) + coord_flip())
    @test plot_will_render(p + geom_rug(outside=true, length=0.02) + facet_wrap(:island))
    grid = TidierPlots.as_GridLayout(p + geom_rug(outside=true))
    @test any(c -> c[1][3] == Makie.Bottom(), grid.content)
    @test_throws "outside" draw_ggplot(p + geom_rug(outside=true) + coord_polar())
    @test plot_will_render(ggplot(penguins, @aes(x = bill_length_mm)) + geom_density() + geom_rug())
end
