"""
    geom_voronoi(aes(...), ...)
    geom_voronoi(plot::GGPlot, aes(...), ...)

Divide the plot into the areas that are closest to each point.

# Required Aesthetics

- `x`
- `y`

Every combination of `x` and `y` should be there only once.

# Optional Aesthetics (see [`aes`](@ref))

- `fill`

# Optional Arguments

- `fill`, `color` / `colour` (outline), `strokewidth`
- `show_generators=false`: draw the points, too

# Examples

```julia
df = DataFrame(x = rand(20), y = rand(20), z = rand(20))
ggplot(df, @aes(x = x, y = y, fill = z)) + geom_voronoi() + geom_point()
```
"""
geom_voronoi = geom_template("geom_voronoi", ["x", "y"], :Voronoiplot;
    pre_function=(aes_dict, args_dict, required_aes, plot_data) ->
        (aes_dict, merge(Dict{String,Any}("show_generators" => false), args_dict), required_aes, plot_data),
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor),
    extra_args=Dict{String,Any}("default_fill" => RGB(0.9, 0.9, 0.9)))

"""
    geom_blank(aes(...), ...)
    geom_blank(plot::GGPlot, aes(...), ...)

Draw nothing, but make room for the data on the axes.

# Required Aesthetics

- `x`
- `y`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_blank()
```
"""
geom_blank = geom_template("geom_blank", ["x", "y"], :Scatter;
    pre_function=(aes_dict, args_dict, required_aes, plot_data) ->
        (filter(p -> p.first in (:x, :y), aes_dict), args_dict, required_aes, plot_data),
    extra_args=Dict{String,Any}("color" => RGBA(0, 0, 0, 0), "markersize" => 0))

@testitem "geom_voronoi and geom_blank" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=[0.0, 1, 0, 1, 0.4], y=[0.0, 0, 1, 1, 0.6], z=1:5, g=["a", "a", "b", "b", "c"])
    p = ggplot(df, @aes(x = x, y = y))
    @test plot_will_render(p + geom_voronoi())
    @test plot_will_render(p + geom_voronoi(@aes(fill = z), color="white"))
    # every group is part of the same division
    q = p + geom_voronoi(@aes(fill = g))
    @test length(TidierPlots.as_GridLayout(q).content[1][2].content[1][2].plots) == 1
    @test plot_will_render(q + coord_flip())

    # the axes are the same as with points
    limits(p) = (f = draw_ggplot(p).figure; Makie.update_state_before_display!(f); f.content[1].finallimits[])
    @test limits(p + geom_blank()) == limits(p + geom_point())
    blank = only(TidierPlots.as_GridLayout(p + geom_blank()).content[1][2].plots)
    @test blank.kwargs[:markersize] == 0
    @test Makie.to_color(blank.kwargs[:color]).alpha == 0
    @test length(TidierPlots.as_GridLayout(ggplot(df, @aes(x = g, y = y, color = g)) + geom_blank()).content) == 1
end
