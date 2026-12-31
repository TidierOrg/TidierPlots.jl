"""
Internal function. The index of the hexagon that is closest to each point. Hexagons are `w` wide, and
their rows are `h` apart. Every second row is moved by half of the width.
"""
function hex_index(x, y, x0, y0, w, h)
    return map(x, y) do a, b
        u, v = (a - x0) / w, (b - y0) / h
        best, found = Inf, (0, 0)
        for j in floor(Int, v):floor(Int, v)+1
            shift = isodd(j) ? 0.5 : 0.0
            i = round(Int, u - shift)
            # rows of regular hexagons are √3/2 times their width apart
            d = (u - shift - i)^2 + 3 / 4 * (v - j)^2
            d < best - 1e-12 && ((best, found) = (d, (i, j)))
        end
        found
    end
end

function hexagon((i, j), x0, y0, w, h)
    x, y = x0 + w * (i + (isodd(j) ? 0.5 : 0.0)), y0 + h * j
    return Makie.Polygon([Point2d(x + a * w, y + b * h) for (a, b) in
                          ((0, 2 / 3), (-1 / 2, 1 / 3), (-1 / 2, -1 / 3), (0, -2 / 3), (1 / 2, -1 / 3), (1 / 2, 1 / 3))])
end

function compute_hex(aes_dict, args_dict, required_aes, plot_data)
    bins, binwidth = pop!(args_dict, :bins, 30), pop!(args_dict, :binwidth, nothing)
    each(v, i) = v isa Union{Tuple,AbstractVector} ? v[i] : v
    scales = (scale_functions(args_dict, :x), scale_functions(args_dict, :y))
    plot_data = on_scale(on_scale(plot_data, :x, scales[1][1]), :y, scales[2][1])
    (x0, w), (y0, h) = map(enumerate((:x, :y))) do (i, col)
        lo, hi = Float64.(scales[i][1].(args_dict[:data_range][col]))
        size = !isnothing(binwidth) ? each(binwidth, i) : hi > lo ? (hi - lo) / each(bins, i) : 1.0
        size > 0 || throw(ArgumentError("the size of the hexagons should be larger than zero."))
        (lo, size)
    end
    cells = DataFrame(cell=hex_index(plot_data.x, plot_data.y, x0, y0, w, h))
    # with a fill, every group has its own hexagons, which show the fill instead of the count
    if hasproperty(plot_data, :color) && _is_discrete(plot_data.color)
        cells.color, cells.group = plot_data.color, plot_data.group
        cells = unique(cells)
    else
        cells.weight = hasproperty(plot_data, :weight) ? plot_data.weight : ones(Int, nrow(plot_data))
        cells = sort!(combine(groupby(cells, :cell), :weight => sum => :count), :cell)
        cells.color, cells.group = copy(cells.count), fill(1, nrow(cells))
        count_variables!(cells)
    end
    back(p) = Point2d(scales[1][2](p[1]), scales[2][2](p[2]))
    cells.points = [Makie.Polygon(back.(hexagon(c, x0, y0, w, h).exterior)) for c in cells.cell]
    return (aes_dict, args_dict, ["points"], select!(cells, Not(:cell)))
end

"""
    geom_hex(aes(...), ...)
    geom_hex(plot::GGPlot, aes(...), ...)

Divide the plot into hexagons, and color them by the number of observations in each one.

# Required Aesthetics

- `x`
- `y`

# Optional Arguments

- `bins=30`: number of hexagons in each direction, or a tuple of two numbers
- `binwidth`: width of the hexagons and distance between their rows, as a number or a tuple. Used
  instead of `bins`
- `alpha`

Use a continuous fill scale, such as [`scale_fill_viridis_c`](@ref scale_color_viridis_c), to change the colors.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_hex(bins = 15)
```
"""
geom_hex = geom_template("geom_hex", ["x", "y"], :Poly;
    post_function=compute_hex,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))

@testitem "geom_hex" setup = [TidierPlotsSetup] begin
    # centers belong to their own hexagon, and rows are shifted
    @test TidierPlots.hex_index([0, 1, 0.5, 0.45], [0, 0, 1, 0.1], 0, 0, 1, 1) == [(0, 0), (1, 0), (0, 1), (0, 0)]
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
    out(bins) = TidierPlots.compute_hex(Dict(), Dict{Symbol,Any}(:bins => bins, :data_range =>
            Dict(:x => extrema(penguins.bill_length_mm), :y => extrema(penguins.bill_depth_mm))), ["x", "y"],
        DataFrame(x=penguins.bill_length_mm, y=penguins.bill_depth_mm, group=1))[4]
    # every observation is counted once
    @test sum(out(10).count) == sum(out((5, 20)).count) == nrow(penguins)
    @test allunique(first(h.exterior) for h in out(10).points)

    bar = TidierPlots.as_GridLayout(p + geom_hex(bins=10)).content[2][2].content[1][2]
    @test bar.kwargs[:label] == "count"
    @test plot_will_render(p + geom_hex(binwidth=(5, 1)) + scale_fill_viridis_c() + facet_wrap(:species))
    @test plot_will_render(p + geom_hex(@aes(fill = species), alpha=0.5) + coord_flip())
    @test !plot_images_equal(p + geom_hex(), p + geom_hex() + scale_fill_gradient(low="white", high="red"))
    @test_throws ArgumentError draw_ggplot(p + geom_hex(binwidth=0))
end
