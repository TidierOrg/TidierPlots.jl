function handle_beeswarm(aes_dict, args_dict, required_aes, plot_data)
    args_dict["position"] = "beeswarm"
    haskey(args_dict, "spacing") && (args_dict["beeswarm_spacing"] = pop!(args_dict, "spacing"))
    return (aes_dict, args_dict, required_aes, plot_data)
end

"""
Internal function. How far to move points with the values `v`, so that all of them are at least 1
apart. Each point goes to the free place that is closest to the middle.
"""
function beeswarm_offsets(v)
    order = sortperm(v)
    offset = zeros(length(v))
    first_near = 1
    for (n, i) in enumerate(order)
        while v[i] - v[order[first_near]] >= 1
            first_near += 1
        end
        near = order[first_near:n-1]
        reach = [sqrt(1 - (v[i] - v[j])^2) for j in near]
        places = vcat(0.0, offset[near] .+ reach, offset[near] .- reach)
        free = [p for p in places if all(abs(p - offset[j]) >= r - 1e-9 for (j, r) in zip(near, reach))]
        offset[i] = argmin(abs, free)
    end
    return offset
end

"""
    geom_beeswarm(aes(...); ...)
    geom_beeswarm(plot::GGPlot, aes(...); ...)

Points that are placed next to each other within each category, so that they do not overlap. See
[`geom_quasirandom`](@ref) for a spread that follows the density, which is better for a lot of data.

# Required Aesthetics

- `x`
- `y`

One of them is usually a category. If only `y` is one, the points are moved vertically.

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`, `fill`, `shape`, `size`, `alpha`

# Optional Arguments

- `spacing=1`: distance between the points. 1 fits points of the default size in a plot of the default
  size. Use a larger number for larger points or smaller plots
- `dodge_width`: total width of the groups at one position, to place them side by side
- all options of [`geom_point`](@ref)

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species, y = body_mass_g)) + geom_beeswarm()
```
"""
geom_beeswarm = geom_template("geom_beeswarm", ["x", "y"], :Scatter;
    pre_function=(args...) -> handle_beeswarm(handle_point_color_and_fill(args...)...))

@testitem "geom_beeswarm" setup = [TidierPlotsSetup] begin
    v = 5 .* rand(MersenneTwister(1), 60)
    offset = TidierPlots.beeswarm_offsets(v)
    @test all(hypot(v[i] - v[j], offset[i] - offset[j]) >= 1 - 1e-6 for i in 1:60 for j in 1:i-1)
    @test TidierPlots.beeswarm_offsets([1.0, 5, 3]) == [0, 0, 0]
    @test sort(TidierPlots.beeswarm_offsets([2.0, 2, 2])) == [-1, 0, 1]

    p = ggplot(penguins, @aes(x = species, y = body_mass_g))
    points(p) = only(TidierPlots.as_GridLayout(p).content[1][2].plots)
    drawn = points(p + geom_beeswarm())
    @test drawn.args[2] == penguins.body_mass_g
    @test all(abs.(drawn.args[1] .- TidierPlots.levelcode.(CategoricalArray(penguins.species))) .< 0.5)
    @test plot_images_equal(p + geom_beeswarm(spacing=0), p + geom_point())
    @test plot_will_render(p + geom_beeswarm(@aes(color = sex), dodge_width=0.8, spacing=0.5) + facet_wrap(:island))
    @test plot_images_equal(ggplot(penguins, @aes(x = body_mass_g, y = species)) + geom_beeswarm(), p + geom_beeswarm() + coord_flip())
end
