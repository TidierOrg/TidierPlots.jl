"""
    ggplot(data, aes(...))
    ggplot(data)
    ggplot()

Create a plot. The data and aesthetics that are given here are used by all layers, unless they have their own. Add layers, scales and other parts with `+`.

# Arguments

- `data`: a `DataFrame`, another table, or an object that [`fortify`](@ref) can convert
- `aes(...)`: which columns are used for what, see [`aes`](@ref)

# Examples

```julia
penguins = penguins_data();

ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()
ggplot(penguins) + geom_point(@aes(bill_length_mm, bill_depth_mm, color = species))
ggplot() + geom_point(penguins, @aes(bill_length_mm, bill_depth_mm))
```
"""
function ggplot(args...; kwargs...)
    aes_dict, args_dict = extract_plot_aes(args, kwargs)
    data = pop!(args_dict, "data", nothing)

    current = get_theme()
    GGPlot([],
        aes_dict,
        isnothing(data) ? nothing : to_dataframe(data),
        merge_options(current.options, AxisOptions(args_dict, Dict(), Dict())),
        current.base,
        nothing)
end

@testitem "data" begin
    using DataFrames
    @test_throws ArgumentError ggplot(data=["not", "a", "DataFrame"])
    @test_throws ArgumentError geom_point((data = ["not", "a", "DataFrame"]),
        aes(x=:x, y=:y))

    @test c(1, 2, 3) == [1, 2, 3]
    @test_nowarn c(1, 2, 3)

    gg1 = ggplot(data=DataFrame(a=[1, 2]))
    gg2 = ggplot(DataFrame(a=[1, 2]))

    @test all(gg1.data.a .== gg2.data.a)
end

@testitem "inherit aes" setup = [TidierPlotsSetup] begin
    t = ggplot(penguins, aes(color = :species)) +
        geom_point(aes(x = :bill_length_mm, y = :bill_depth_mm), inherit_aes = false)

    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]
            )
        )
    )

    @test plot_images_equal(t, m)
end

@testitem "unsupported options" begin
    using DataFrames
    @test_throws ArgumentError draw_ggplot(ggplot(DataFrame(x = [1,2], y = [1,2])) + geom_point(aes(x = :x, y = :y), unsuparg = 1))
end
