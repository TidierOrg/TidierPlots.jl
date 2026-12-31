function compute_raster(aes_dict, args_dict, required_aes, plot_data)
    ticks = get!(args_dict, :axis_options, Dict{Symbol,Any}())
    out = discrete_to_position!(copy(plot_data), :x, ticks)
    out = discrete_to_position!(out, :y, ticks)
    return (aes_dict, args_dict, required_aes, out)
end

# the places of rows or columns of an image, the number of the one that each value is in, and whether they are evenly spaced
function raster_grid(v, just)
    v = Float64.(v)
    values_ = sort(unique(v))
    length(values_) == 1 && return [values_[1] - (1 - just), values_[1] + just], ones(Int, length(v)), true
    step = minimum(diff(values_))
    places = (values_ .- values_[1]) ./ step
    if all(abs.(places .- round.(places)) .< 1e-3 .* max.(places, 1)) && places[end] < 20 * length(values_)
        n = round(Int, places[end])
        step = (values_[end] - values_[1]) / n
        edges = [values_[1] + (i - (1 - just)) * step for i in 0:n+1]
        return edges, round.(Int, (v .- values_[1]) ./ step) .+ 1, true
    end
    middle = (values_[1:end-1] .+ values_[2:end]) ./ 2
    index = Dict(x => i for (i, x) in enumerate(values_))
    return [2values_[1] - middle[1]; middle; 2values_[end] - middle[end]], [index[x] for x in v], false
end

"""
Internal function. An image from the places and colors of its pixels.
"""
function raster_layers(data, options::Dict)
    x, y = data
    ex, ix, even_x = raster_grid(x, get(options, :hjust, 0.5))
    ey, iy, even_y = raster_grid(y, get(options, :vjust, 0.5))
    colors = fill(RGBA{Float32}(0, 0, 0, 0), length(ex) - 1, length(ey) - 1)
    given = options[:color]
    kept = Dict{Symbol,Any}(k => v for (k, v) in options if k == :alpha)
    for i in eachindex(ix)
        colors[ix[i], iy[i]] = Makie.to_color(given isa AbstractVector ? given[i] : given)
    end
    interpolate = get(options, :interpolate, false)
    if interpolate && even_x && even_y
        return [LayerSpec(:Image, Any[(ex[1], ex[end]), (ey[1], ey[end]), colors], merge(kept, Dict{Symbol,Any}(:interpolate => true)))]
    end
    interpolate && @warn "Pixels that are not evenly spaced can't be interpolated."
    return [LayerSpec(:Heatmap, Any[ex, ey, colors], kept)]
end

"""
    geom_raster(aes(...), ...)
    geom_raster(plot::GGPlot, aes(...), ...)

Draw a picture with a pixel for every row. This is a faster version of [`geom_tile`](@ref) for tiles that all have the same
size. Combinations of `x` and `y` that are not in the data are transparent.

# Required Aesthetics

- `x`, `y`: the centers of the pixels

# Optional Aesthetics (see [`aes`](@ref))

- `fill`, with a `scale_fill_*` function
- `alpha`

# Optional Arguments

- `interpolate=false`: whether the colors change smoothly between the pixels
- `hjust=0.5`, `vjust=0.5`: where the pixels are relative to `x` and `y`. With 0, `x` is their right end, and with 1, their left end
- `fill`, `alpha`

The axes end where the picture ends. `geom_raster` can't be used with [`coord_polar`](@ref).

# Examples

```julia
grid = DataFrame([(x = x, y = y, z = sin(x) * cos(y)) for x in 0:0.2:6 for y in 0:0.2:6]);
p = ggplot(grid, @aes(x, y, fill = z))

p + geom_raster()
p + geom_raster(interpolate = true)
```
"""
geom_raster = geom_template("geom_raster", ["x", "y"], :Raster; post_function=compute_raster, special_aes=Dict(:fill => :color))

# issue 220
@testitem "geom_raster" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    grid = DataFrame([(x=x, y=y, z=x + y) for x in 1:4 for y in 1:3])
    p = ggplot(grid, @aes(x, y, fill = z))
    raster = only(drawn(p + geom_raster()))
    @test raster.type == :Heatmap
    @test raster.args[1] == 0.5:4.5 && raster.args[2] == 0.5:3.5
    @test size(raster.args[3]) == (4, 3)
    @test raster.args[3][1, 2] == raster.args[3][2, 1] != raster.args[3][1, 1]
    @test only(drawn(p + geom_raster(hjust=0, vjust=1))).args[1:2] == [0:4, 1:4]
    smooth = only(drawn(p + geom_raster(interpolate=true)))
    @test smooth.type == :Image && smooth.args[1] == (0.5, 4.5) && smooth.kwargs[:interpolate]

    # the same as tiles, also if some are missing
    for df in (grid, grid[[1, 2, 5, 12], :])
        q = ggplot(df, @aes(x, y, fill = z)) + coord_cartesian(xlim=(0, 5), ylim=(0, 4))
        @test plot_images_equal(q + geom_raster(), q + geom_tile())
    end
    @test size(only(drawn(p + geom_raster() + coord_flip())).args[3]) == (3, 4)
    @test length(only(drawn(ggplot(DataFrame(x=[1, 2, 5, 5.7], y=1), @aes(x, y)) + geom_raster())).args[1]) == 5
    named = DataFrame(x=["a", "b", "a"], y=["u", "u", "v"], z=["p", "q", "p"])
    for q in (ggplot(named, @aes(x, y, fill = z)) + geom_raster(), p + geom_raster(alpha=0.5) + scale_fill_viridis_c(),
        p + geom_raster() + facet_wrap(:x), p + geom_raster(fill="red"),
        ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_density_2d_filled(contour=false))
        @test plot_will_render(q)
    end
    @test_throws "geom_tile" draw_ggplot(p + geom_raster() + coord_polar())
end
