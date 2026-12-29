# tiles are a heatmap with `z`, and rectangles without it
function handle_tile(aes_dict, args_dict, required_aes, plot_data)
    haskey(aes_dict, :z) && !haskey(aes_dict, :fill) && return (aes_dict, args_dict, required_aes, plot_data)
    args_dict["visual"] = :Poly
    return (Dict{Symbol,Pair}(k => v for (k, v) in aes_dict if k != :z), args_dict, ["x", "y"], plot_data)
end

function stat_tile_or_heatmap(aes_dict, args_dict, required_aes, plot_data)
    get(args_dict, :visual, :Heatmap) == :Poly || return (aes_dict, args_dict, required_aes, plot_data)
    return stat_tile(aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_tile(aes(...), ...)
    geom_tile(plot::GGPlot, aes(...), ...)

Plots a heatmap as a collection of rectangles.

# Details

With `fill`, every row is drawn as a rectangle around `x` and `y`. Any type of data can be used, and
the colors are set with a `scale_fill_*` function.

With `z`, the data is drawn as a heatmap. `x`, `y`, and `z` must all be the same length, and there must be no duplicate (x, y) pairs.
You can think of `x`, `y`, and `z` as triples of the form `(x, y, f(x, y))`.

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
    post_function=stat_tile_or_heatmap,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))

@testitem "geom_tile with fill" setup=[TidierPlotsSetup] begin
    df = DataFrame(x=["a", "b", "a", "b"], y=[1, 1, 2, 2], v=[1.0, 2, 3, 4], g=["p", "q", "q", "p"])
    p = ggplot(df, aes(x=:x, y=:y, fill=:v))
    @test plot_will_render(p + geom_tile())
    @test plot_will_render(p + geom_tile(color="white", width=0.5, height=0.5) + scale_fill_gradient(low="white", high="red"))
    @test plot_will_render(ggplot(df, aes(x=:x, y=:y, fill=:g)) + geom_tile() + facet_wrap(:g) + coord_flip())
end
