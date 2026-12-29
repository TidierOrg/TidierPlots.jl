function handle_quasirandom(aes_dict, args_dict, required_aes, plot_data)
    args_dict["position"] = "quasirandom"
    haskey(args_dict, "width") && (args_dict["quasirandom_width"] = pop!(args_dict, "width"))
    return (aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_quasirandom(aes(...); ...)
    geom_quasirandom(plot::GGPlot, aes(...); ...)

Points that are spread out within each category, to reduce overlap. The spread follows the density
of the data, so that the points have the shape of a violin. Unlike [`geom_jitter`](@ref), the result
is the same every time.

# Required Aesthetics

- `x`
- `y`

One of them is usually a category. If only `y` is one, the points are spread vertically.

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`, `fill`, `shape`, `size`, `alpha`

# Optional Arguments

- `width`: the largest distance that points are moved, in data units (default: 40% of the distance
  between categories)
- `dodge_width`: total width of the groups at one position, to place them side by side
- all options of [`geom_point`](@ref)

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species, y = bill_length_mm)) + geom_quasirandom()

ggplot(penguins, @aes(x = species, y = bill_length_mm, color = sex)) +
    geom_quasirandom(dodge_width = 0.8, width = 0.15)
```
"""
geom_quasirandom = geom_template("geom_quasirandom", ["x", "y"], :Scatter;
    pre_function=(args...) -> handle_quasirandom(handle_point_color_and_fill(args...)...))

# issue 202
@testitem "geom_quasirandom" setup=[TidierPlotsSetup] begin
    @test TidierPlots.van_der_corput.(1:4) == [0.5, 0.25, 0.75, 0.125]
    y = randn(MersenneTwister(1), 200)
    offset = TidierPlots.quasirandom_offsets(y)
    @test all(abs.(offset) .<= 1)
    @test offset == TidierPlots.quasirandom_offsets(y)
    # points are spread more where there are more of them
    @test maximum(abs, offset[abs.(y).<0.5]) > 2 * maximum(abs, offset[abs.(y).>2])
    @test TidierPlots.quasirandom_offsets([1.0]) == [0]
    @test length(unique(TidierPlots.quasirandom_offsets([2.0, 2, 2]))) == 3

    df = DataFrame(x=repeat(["a", "b"], inner=30), y=vcat(y[1:30], y[31:60] .+ 5), g=repeat(["u", "v"], 30))
    ticks = Dict{Symbol,Any}()
    moved(; k...) = TidierPlots.apply_position!(DataFrame(x=df.x, y=df.y, color=df.g, group=1),
        Dict{Any,Any}("position" => "quasirandom", (string(a) => b for (a, b) in k)...), :Scatter, ticks)
    @test moved().y == df.y
    @test all(abs.(moved().x .- repeat([1, 2], inner=30)) .<= 0.4)
    @test all(abs.(moved(quasirandom_width=0.1).x .- repeat([1, 2], inner=30)) .<= 0.1)
    @test ticks[:xticks] == ([1, 2], ["a", "b"])
    dodged = moved(quasirandom_width=0.1, dodge_width=0.8).x
    @test all(abs.(dodged .- repeat([1, 2], inner=30) .- repeat([-0.2, 0.2], 30)) .<= 0.1 + 1e-9)

    p = ggplot(df, aes(x=:x, y=:y))
    @test plot_images_equal(p + geom_quasirandom(width=0), p + geom_point())
    @test plot_will_render(p + geom_quasirandom(aes(color=:g), dodge_width=0.8) + facet_wrap(:g))
    @test plot_images_equal(ggplot(df, aes(x=:y, y=:x)) + geom_quasirandom(), p + geom_quasirandom() + coord_flip())
end
