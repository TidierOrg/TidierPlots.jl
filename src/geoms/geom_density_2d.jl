"""
Internal function. The density of points on a grid of `n` by `n`, with a normal kernel, as MASS::kde2d in R. `h` is the
bandwidth in each direction, 4 times the standard deviation of the kernel.
"""
function density_grid(x, y, w, xs, ys; h=nothing, adjust=1)
    each(v, i) = v isa Union{Tuple,AbstractVector} ? v[i] : v
    bandwidth(v, i) = (isnothing(h) ? density_bandwidth(v, "nrd") : each(h, i) / 4) * each(adjust, i)
    kernel(at, v, s) = [exp(-((a - b) / s)^2 / 2) / (s * sqrt(2π)) for a in at, b in v]
    w = w ./ sum(w)
    return kernel(ys, y, bandwidth(y, 2)) * (w .* kernel(xs, x, bandwidth(x, 1))')
end

function compute_density_grid(aes_dict, args_dict, required_aes, plot_data; filled)
    all(k -> hasproperty(plot_data, k), (:x, :y)) || throw(ArgumentError("$(args_dict[:geom_name]) needs the aesthetics x and y"))
    n, variable = pop!(args_dict, :n, 100), string(pop!(args_dict, :contour_var, "density"))
    variable in ("density", "ndensity", "count") ||
        throw(ArgumentError("contour_var should be \"density\", \"ndensity\" or \"count\", not \"$variable\""))
    h, adjust = pop!(args_dict, :h, nothing), pop!(args_dict, :adjust, 1)
    contour, geom = pop!(args_dict, :contour, true), string(pop!(args_dict, :geom, filled ? "tile" : "point"))
    each(i) = Int(n isa Union{Tuple,AbstractVector} ? n[i] : n)

    fx, back_x = scale_functions(args_dict, :x)
    fy, back_y = scale_functions(args_dict, :y)
    plot_data = on_scale(on_scale(plot_data, :x, fx), :y, fy)
    x, y, w = Float64.(plot_data.x), Float64.(plot_data.y), row_weights(plot_data)
    x == y && @warn "Equal x and y aesthetics detected. This may not be intended."
    xs, ys = collect(range(extrema(x)...; length=each(1))), collect(range(extrema(y)...; length=each(2)))

    surfaces = []
    for g in groupby(plot_data, intersect([:group, :facet], propertynames(plot_data)))
        rows = parentindices(g)[1]
        if length(rows) < 2 || allequal(x[rows]) && allequal(y[rows])
            @warn "The density of fewer than two different points is not drawn."
            continue
        end
        density = density_grid(x[rows], y[rows], w[rows], xs, ys; h, adjust)
        push!(surfaces, (row_constants(plot_data, rows), density, length(rows)))
    end
    isempty(surfaces) && throw(ArgumentError("There are too few points to calculate a density."))
    calculated(d, m) = variable == "density" ? d : variable == "count" ? d .* m : d ./ maximum(d)

    if !contour
        geom in ("tile", "raster", "point") || throw(ArgumentError("Without contours, geom should be \"tile\", \"raster\" or \"point\", not \"$geom\""))
        out = reduce(vcat, map(surfaces) do (constants, d, m)
            cells = DataFrame(x=repeat(back_x.(xs), inner=length(ys)), y=repeat(back_y.(ys), length(xs)), density=vec(d),
                ndensity=vec(d) ./ maximum(d), count=vec(d) .* m, n=m)
            for (k, v) in constants
                cells[!, k] = fill(v, nrow(cells))
            end
            cells
        end)
        if geom == "point"
            args_dict[:visual] = :Scatter
            return (aes_dict, args_dict, ["x", "y"], out)
        end
        args_dict[:visual] = :Poly
        edges(v, back) = back.([v[1] - (v[2] - v[1]) / 2; (v[1:end-1] .+ v[2:end]) ./ 2; v[end] + (v[end] - v[end-1]) / 2])
        ex, ey = edges(xs, back_x), edges(ys, back_y)
        cells = vec([Rect2f(ex[i], ey[j], ex[i+1] - ex[i], ey[j+1] - ey[j]) for j in eachindex(ys), i in eachindex(xs)])
        out.points = repeat(cells, length(surfaces))
        if !hasproperty(out, :color) && !haskey(args_dict, :fill)
            out.color = out.density
            args_dict[:calculated_aes] = Dict{Symbol,Pair}(:fill => after_stat(:density))
        end
        return (aes_dict, args_dict, ["points"], select!(out, Not([:x, :y])))
    end

    surfaces = [(constants, back_x.(xs), back_y.(ys), calculated(d, m)) for (constants, d, m) in surfaces]
    range_ = (minimum(minimum(s[4]) for s in surfaces), maximum(maximum(s[4]) for s in surfaces))
    required, out = contours_of(surfaces, range_, args_dict; filled)
    return (aes_dict, args_dict, required, out)
end

"""
    geom_density_2d(aes(...), ...)
    geom_density_2d(plot::GGPlot, aes(...), ...)
    geom_density_2d_filled(aes(...), ...)
    geom_density_2d_filled(plot::GGPlot, aes(...), ...)

Show where most points are, with contours of a two-dimensional kernel density. They are also called `geom_density2d` and
`geom_density2d_filled`. See [`geom_contour`](@ref) for the contours of a variable.

# Required Aesthetics

- `x`
- `y`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`, `linetype`, `linewidth`, `alpha`, `group`, `weight`, and `fill` for `geom_density_2d_filled`

# Optional Arguments

- `bins`: the number of bands between the lines
- `binwidth`: the distance between the levels
- `breaks`: the levels, or a function that calculates them from the range of the density
- `contour_var`: what the contours are of: "density" (default), "ndensity" (with a maximum of 1 for each group) or "count"
  (the density times the number of points)
- `adjust=1`: multiplies the bandwidth, as a number or a tuple for `x` and `y`
- `h`: the bandwidth, as a number or a tuple
- `n=100`: the number of points of the grid in each direction
- `contour=true`: with `false`, the density is shown without contours, as `geom`: "tile" or "point"
- `colormap` / `palette`: the colors of the levels, which are used unless there is a `color` (or a `fill`)
- `color` / `colour`, `fill`, `linewidth`, `linetype`, `alpha`

# Calculated variables (see [`after_stat`](@ref))

- `level`, `nlevel`, `piece`, and `level_low`, `level_mid` and `level_high`, as in [`geom_contour`](@ref)
- `density`, `ndensity`, `count` and `n`, without contours

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
p + geom_point() + geom_density_2d()
p + geom_density_2d(@aes(color = species), contour_var = "ndensity", bins = 5)
p + geom_density_2d_filled()
p + geom_density_2d_filled(contour = false)
p + geom_density_2d(@aes(size = after_stat(density)), contour = false, n = 20)
```
"""
geom_density_2d = geom_template("geom_density_2d", ["x", "y"], :Lines;
    post_function=WholeLayer((args...) -> compute_density_grid(args...; filled=false)), grouping_aes=[:linestyle, :color])

geom_density_2d_filled = geom_template("geom_density_2d_filled", ["x", "y"], :Poly;
    post_function=WholeLayer((args...) -> compute_density_grid(args...; filled=true)), grouping_aes=[:color],
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor, :linewidth => :strokewidth))

@doc (@doc geom_density_2d) geom_density_2d_filled

geom_density2d = geom_density_2d
geom_density2d_filled = geom_density_2d_filled

# issue 222
@testitem "geom_density_2d" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))

    # the density is a density, and does not come back at the other side
    x, y = [0.0, 1, 2, 3], [0.0, 2, 1, 5]
    grid = -20:0.1:25
    d = TidierPlots.density_grid(x, y, ones(4), grid, grid)
    @test sum(d) * 0.01 ≈ 1 atol = 1e-3
    @test sum(d .* grid') * 0.01 ≈ 1.5 atol = 1e-3
    @test sum(d .* grid) * 0.01 ≈ 2 atol = 1e-3
    @test TidierPlots.density_grid([0.0, 0.1], [0.0, 0.1], ones(2), [0.0, 5], [0.0, 5]; h=1)[2, 2] < 1e-20

    lines = drawn(p + geom_density_2d(breaks=[0.001, 0.005]))
    @test length(unique(Makie.to_color(l.kwargs[:color]) for l in lines)) == 2
    @test all(l -> l.type == :Lines, lines)
    @test length(drawn(p + geom_density_2d(bins=3, color="red"))) < length(drawn(p + geom_density_2d(binwidth=0.001, color="red")))
    # groups and facets have the same levels
    levels(q) = length(unique(Makie.to_color(b.kwargs[:color]) for b in drawn(q)))
    @test levels(p + geom_density_2d(@aes(group = species), contour_var="ndensity", breaks=[0.5])) == 1
    @test levels(p + geom_density_2d(@aes(color = species))) == 3
    # colors of groups are the same as in other layers
    colors(g) = Set(RGB(Makie.to_color(b.kwargs[:color])) for b in drawn(p + g))
    @test colors(geom_density_2d(@aes(color = species))) == colors(geom_line(@aes(color = species)))

    for g in (geom_density_2d(@aes(color = after_stat(level))), geom_density2d(n=30, adjust=2, h=(3, 1)), geom_density_2d(contour_var="count"),
        geom_density_2d(@aes(size = after_stat(density)), contour=false, n=10), geom_density_2d(@aes(weight = body_mass_g)),
        geom_density_2d_filled(), geom_density2d_filled(alpha=0.5), geom_density_2d_filled(contour=false, n=(20, 30)),
        geom_density_2d_filled(@aes(fill = after_stat(count)), contour=false, n=20))
        @test plot_will_render(p + g)
    end
    @test plot_will_render(p + geom_density_2d_filled() + facet_wrap(:species))
    @test plot_will_render(p + geom_density_2d(contour=false, geom="raster", n=20) + scale_x_log10() + scale_fill_viridis_c())
    @test_throws ArgumentError drawn(p + geom_density_2d(contour_var="nope"))
    @test_logs (:warn, "Equal x and y aesthetics detected. This may not be intended.") match_mode = :any drawn(
        ggplot(penguins, @aes(x = bill_length_mm, y = bill_length_mm)) + geom_density_2d())
end
