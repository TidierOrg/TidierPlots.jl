# tiles are a heatmap with `z`, and rectangles without it
function handle_tile(aes_dict, args_dict, required_aes, plot_data)
    haskey(aes_dict, :z) && !haskey(aes_dict, :fill) && return (aes_dict, args_dict, required_aes, plot_data)
    args_dict["visual"] = :Poly
    return (Dict{Symbol,Pair}(k => v for (k, v) in aes_dict if k != :z), args_dict, ["x", "y"], plot_data)
end

function compute_tile_or_heatmap(aes_dict, args_dict, required_aes, plot_data)
    get(args_dict, :visual, :Heatmap) == :Poly || return (aes_dict, args_dict, required_aes, plot_data)
    return compute_tile(aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_tile(aes(...), ...)
    geom_tile(plot::GGPlot, aes(...), ...)

Plots a heatmap as a collection of rectangles.

# Details

With `fill`, every row is drawn as a rectangle around `x` and `y`. Any type of data can be used, and
the colors are set with a `scale_fill_*` function.

With `z`, the data is drawn as a heatmap. `x`, `y`, and `z` must all be the same length, and there must be no duplicate (x, y) pairs.
You can think of `x`, `y`, and `z` as triples of the form `(x, y, f(x, y))`. The colors are set with
`colormap`, or with a continuous `scale_fill_*` function, and are explained by a colorbar. Use
`guides(z = "none")` to hide it, and `labs(z = "...")` to change its title.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Heatmap)

# Required Aesthetics

- `x`
- `y`
- `z` or `fill`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`: outline (only with `fill`)
- `width`, `height` (only with `fill`)

# Optional Arguments

- `width`, `height`: size of the rectangles, in data units (only with `fill`)
- `interpolate=false`
- `colormap` / `palette`
- `alpha`

# Examples

```julia
function mandelbrot(x, y)
    z = c = x + y*im
    for i in 1:30.0; abs(z) > 2 && return i; z = z^2 + c; end; 0
end

xs = -2:0.01:1
ys = -1.1:0.01:1.1
xys = Iterators.product(xs, ys) |> collect |> vec
zs = map(xy -> mandelbrot(xy[1], xy[2]), xys)

df = DataFrame(
    x = first.(xys),
    y = last.(xys),
    z = zs
)

ggplot(df, @aes(x = x, y = y, z = z)) + geom_tile()
```
"""
geom_tile = geom_template("geom_tile", ["x", "y", "z"], :Heatmap;
    pre_function=handle_tile,
    post_function=compute_tile_or_heatmap,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))

@testitem "geom_tile with fill" setup=[TidierPlotsSetup] begin
    df = DataFrame(x=["a", "b", "a", "b"], y=[1, 1, 2, 2], v=[1.0, 2, 3, 4], g=["p", "q", "q", "p"])
    p = ggplot(df, aes(x=:x, y=:y, fill=:v))
    @test plot_will_render(p + geom_tile())
    @test plot_will_render(p + geom_tile(color="white", width=0.5, height=0.5) + scale_fill_gradient(low="white", high="red"))
    @test plot_will_render(ggplot(df, aes(x=:x, y=:y, fill=:g)) + geom_tile() + facet_wrap(:g) + coord_flip())
end

# issue 210
@testitem "geom_tile colorbar" setup=[TidierPlotsSetup] begin
    df = DataFrame(x=repeat(1:4, 4), y=repeat(1:4, inner=4), z=1.0:16, g=repeat(["a", "b"], inner=8))
    p = ggplot(df, aes(x=:x, y=:y, z=:z))
    grid(q) = TidierPlots.as_GridLayout(q)
    bar(q) = grid(q).content[2][2].content[1][2]
    axis(q) = (first_axis(x) = x isa Makie.BlockSpec ? x : first_axis(x.content[1][2]); first_axis(grid(q)))

    @test bar(p + geom_tile()).type == :Colorbar
    @test bar(p + geom_tile()).kwargs[:label] == "z"
    @test bar(p + geom_tile()).kwargs[:limits] == (1, 16)
    @test bar(p + geom_tile() + labs(z="Height")).kwargs[:label] == "Height"
    @test length(grid(p + geom_tile() + guides(z="none")).content) == 1

    # the bar has the colors of the tiles
    for q in (p + geom_tile(colormap=:thermal), p + geom_tile() + scale_fill_continuous(palette=:thermal))
        colors = bar(q).kwargs[:colormap]
        @test first(colors) ≈ RGB(first(ColorSchemes.thermal)) atol = 0.01
        @test last(colors) ≈ RGB(last(ColorSchemes.thermal)) atol = 0.01
    end
    @test plot_images_equal(p + geom_tile(colormap=:thermal), p + geom_tile() + scale_fill_continuous(palette=:thermal))
    @test plot_will_render(p + geom_tile() + scale_fill_binned(palette=:viridis))
    @test bar(p + geom_tile(colorrange=(0, 20))).kwargs[:limits] == (0, 20)

    # facets are drawn with the same range as the bar
    facets = grid(p + geom_tile() + facet_wrap(:g)).content[1][2].content[1][2].content
    axes = [a for (_, a) in facets if a.type == :Axis]
    @test all(a -> Tuple(a.plots[1].kwargs[:colorrange]) == (1, 16), axes)

    # gaps and constant values
    @test bar(ggplot(DataFrame(x=1:3, y=1:3, z=[1, NaN, 3]), aes(x=:x, y=:y, z=:z)) + geom_tile()).kwargs[:limits] == (1, 3)
    @test plot_will_render(ggplot(DataFrame(x=1:3, y=1:3, z=1), aes(x=:x, y=:y, z=:z)) + geom_tile())
end
