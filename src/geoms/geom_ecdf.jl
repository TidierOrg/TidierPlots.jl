"""
    geom_ecdf(aes(...), ...)
    geom_ecdf(plot::GGPlot, aes(...), ...)
    stat_ecdf(aes(...); geom = "step", ...)

Draw the empirical cumulative distribution: the share of the data that is at or below each value.

# Required Aesthetics

- `x`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `pad=true`: continue the line a little before the first value and after the last
- `color` / `colour`, `linewidth`, `linestyle` / `linetype`, `alpha`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, color = species)) + stat_ecdf()
```
"""
geom_ecdf = geom_template("stat_ecdf", ["x"], :Stairs;
    post_function=by_group(compute_ecdf_steps), grouping_aes=[:color, :colour])

@testitem "stat_ecdf" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=[1.0, 2, 2, 4], group=1)
    args = Dict{Symbol,Any}(:data_range => Dict(:x => (1.0, 4.0)), :pad => false)
    out = TidierPlots.compute_ecdf_steps(Dict(), args, ["x"], df)[4]
    @test out.x == [1, 1, 2, 4, 4]
    @test out.y == [0, 0.25, 0.75, 1, 1]
    p = ggplot(penguins, @aes(x = bill_length_mm, color = species))
    @test plot_will_render(p + stat_ecdf())
    @test plot_will_render(p + stat_ecdf(linewidth=2) + coord_flip())
end
