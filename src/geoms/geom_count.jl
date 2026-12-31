"""
    geom_count(aes(...), ...)
    geom_count(plot::GGPlot, aes(...), ...)

Count the observations at each location, and show the number as the size of a point.

# Required Aesthetics

- `x`
- `y`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `color` / `colour`
- `shape` / `marker`
- `alpha`

Use `scale_size(range = [smallest, largest])` to change the sizes.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species, y = island)) + geom_count()
```
"""
geom_count = geom_template("geom_count", ["x", "y"], :Scatter; post_function=compute_sum)

@testitem "geom_count" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=[1, 1, 2], y=[1, 1, 3], group=1)
    @test TidierPlots.compute_sum(Dict(), Dict(), ["x", "y"], df)[4].markersize == [2, 1]
    p = ggplot(penguins, @aes(x = species, y = island)) + geom_count()
    @test plot_will_render(p)
    @test plot_will_render(p + scale_size(range=[5, 40]))
    legend = TidierPlots.as_GridLayout(p).content[2][2].content[1][2]
    @test legend.kwargs[:entrygroups][1][1] == "n"
end
