"""
    geom_bin_2d(aes(...), ...)
    geom_bin2d(...)

Divide the plot into rectangles, and color them by the number of observations in each one.

# Required Aesthetics

- `x`
- `y`

# Optional Arguments

- `bins=30`: number of bins in each direction, or a tuple of two numbers
- `binwidth`: width and height of the bins, as a number or a tuple. Used instead of `bins`
- `alpha`

Use a continuous fill scale, such as [`scale_fill_viridis_c`](@ref scale_color_viridis_c), to change the colors.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_bin_2d(bins = 15)
```
"""
geom_bin_2d = geom_template("geom_bin_2d", ["x", "y"], :Poly;
    post_function=compute_bin_2d,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))
geom_bin2d = geom_bin_2d

@testitem "geom_bin_2d" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=[0.0, 0.1, 1], y=[0.0, 0.1, 1], group=1)
    args = Dict{Symbol,Any}(:data_range => Dict(:x => (0.0, 1.0), :y => (0.0, 1.0)), :bins => 2)
    out = TidierPlots.compute_bin_2d(Dict(), args, ["x", "y"], df)[4]
    @test out.color == [2, 1]
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
    @test plot_will_render(p + geom_bin_2d())
    @test plot_will_render(p + geom_bin2d(binwidth=(5, 1)) + scale_fill_viridis_c() + facet_wrap(:species))
    bar = TidierPlots.as_GridLayout(p + geom_bin_2d(bins=10)).content[2][2].content[1][2]
    @test bar.kwargs[:label] == "count"
end


@testitem "fill of geom_bin_2d" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_bin_2d()
    @test !plot_images_equal(p, p + scale_fill_gradient(low="white", high="red"))
    q = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, fill = species)) + geom_bin_2d()
    legend = TidierPlots.as_GridLayout(q).content[2][2].content[1][2].kwargs[:entrygroups]
    @test legend[1][1] == "species"
end
