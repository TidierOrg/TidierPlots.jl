function compute_waterfall(aes_dict, args_dict, required_aes, plot_data)
    ticks = get!(args_dict, :axis_options, Dict{Symbol,Any}())
    w = pop!(args_dict, :width, 0.9 * args_dict[:data_resolution][:x])
    out = sort!(discrete_to_position!(copy(plot_data), :x, ticks), :x)
    top = cumsum(Float64.(out.y))
    bottom = vcat(0.0, top[1:end-1])
    out.points = _rectangles(out.x, (top .+ bottom) ./ 2, w, abs.(top .- bottom))
    return (aes_dict, args_dict, ["points"], select!(out, Not([:x, :y])))
end

"""
    geom_waterfall(aes(...), ...)
    geom_waterfall(plot::GGPlot, aes(...), ...)

Draw bars that start where the previous one ends, to show how changes add up. Bars are in the order of
`x`. Use a CategoricalArray to choose the order of text.

# Required Aesthetics

- `x`
- `y`: the change, which can be negative

# Optional Aesthetics (see [`aes`](@ref))

- `fill`, `color` / `colour` (outline)

# Optional Arguments

- `width`: width of the bars, in data units (default: 90% of the distance between them)
- `fill`, `color` / `colour`, `strokewidth`, `alpha`

# Examples

```julia
df = DataFrame(month = 1:5, change = [5, 3, -4, 2, -1])
df.sign = ifelse.(df.change .> 0, "up", "down")
ggplot(df, @aes(x = month, y = change, fill = sign)) + geom_waterfall()
```
"""
geom_waterfall = geom_template("geom_waterfall", ["x", "y"], :Poly;
    post_function=compute_waterfall,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))

@testitem "geom_waterfall" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=[2, 1, 3], y=[3, 5, -4], g=["a", "a", "b"])
    p = ggplot(df, @aes(x = x, y = y)) + geom_waterfall(width=1)
    bars = only(TidierPlots.as_GridLayout(p).content[1][2].plots).args[1]
    @test bars == [Rect2f(0.5, 0, 1, 5), Rect2f(1.5, 5, 1, 3), Rect2f(2.5, 4, 1, 4)]
    q = ggplot(df, @aes(x = x, y = y, fill = g)) + geom_waterfall()
    # colors do not start a new series
    @test length(only(TidierPlots.as_GridLayout(q).content[1][2].content[1][2].plots).args[1]) == 3
    @test plot_will_render(q + coord_flip())
    @test plot_will_render(ggplot(DataFrame(x=["a", "b"], y=[1, 2]), @aes(x = x, y = y)) + geom_waterfall())
end
