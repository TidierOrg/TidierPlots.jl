"""
Internal function. The intercept and slope of the line that minimizes the quantile loss.
"""
function quantile_line(x, y, q, w=ones(length(x)))
    0 < q < 1 || throw(ArgumentError("quantiles should be between 0 and 1, not $q"))
    n = length(x)
    middle, sx = sum(x) / n, maximum(x) - minimum(x)
    sy = maximum(y) - minimum(y)
    # the smallest value with at least a share of q of the weights at or below it
    same, total = allequal(w), sum(w)
    k = clamp(ceil(Int, n * q - 1e-9), 1, n)
    function pick(r)
        same && return partialsort(r, k)
        order = sortperm(r)
        below = cumsum(w[order])
        return r[order[min(searchsortedfirst(below, q * total - 1e-9 * total), n)]]
    end
    (sx == 0 || sy == 0) && return pick(y), 0.0
    u, v = (x .- middle) ./ sx, (y .- minimum(y)) ./ sy

    # for a given slope, the best intercept is a quantile of what is left, and the loss is a convex
    # function of the slope
    intercept(b) = pick(v .- b .* u)
    function loss(b)
        r = v .- b .* u
        a = pick(r)
        return sum(c * (e - a) * (q - (e < a)) for (e, c) in zip(r, w))
    end
    width = 1.0
    while min(loss(-width), loss(width)) <= loss(0.0) && width < 1e6
        width *= 2
    end
    lo, hi = -width, width
    g = (sqrt(5) - 1) / 2
    c, d = hi - g * (hi - lo), lo + g * (hi - lo)
    fc, fd = loss(c), loss(d)
    while hi - lo > 1e-10 * width
        if fc <= fd
            hi, d, fd = d, c, fc
            c = hi - g * (hi - lo)
            fc = loss(c)
        else
            lo, c, fc = c, d, fd
            d = lo + g * (hi - lo)
            fd = loss(d)
        end
    end
    b = (lo + hi) / 2
    slope = b * sy / sx
    return minimum(y) + intercept(b) * sy - slope * middle, slope
end

function stat_quantile(aes_dict, args_dict, required_aes, plot_data)
    x, y = Float64.(plot_data.x), Float64.(plot_data.y)
    w = row_weights(plot_data)
    ends = collect(extrema(x))
    parts = map(collect(pop!(args_dict, :quantiles, [0.25, 0.5, 0.75]))) do q
        a, b = quantile_line(x, y, q, w)
        part = DataFrame(x=ends, y=a .+ b .* ends, quantile=Float64(q))
        part.group = fill(string(first(plot_data.group), "\x1f", q), 2)
        part
    end
    out = reduce(vcat, parts)
    # the lines have new groups, so colors have to be passed on here
    for col in setdiff(propertynames(plot_data), propertynames(out))
        allequal(plot_data[!, col]) && (out[!, col] = plot_data[fill(1, nrow(out)), col])
    end
    return (aes_dict, args_dict, ["x", "y"], out)
end

"""
    geom_quantile(aes(...), ...)
    geom_quantile(plot::GGPlot, aes(...), ...)

Fit straight lines to quantiles of `y`, with quantile regression. For example, about a quarter of
the data is below the line for the quantile 0.25.

# Required Aesthetics

- `x`
- `y`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `quantiles=[0.25, 0.5, 0.75]`: the quantiles to draw
- `color` / `colour`, `linewidth`, `linestyle` / `linetype`, `alpha`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = body_mass_g)) +
    geom_point() + geom_quantile(quantiles = [0.1, 0.5, 0.9])
```
"""
geom_quantile = geom_template("geom_quantile", ["x", "y"], :Lines;
    post_function=by_group(stat_quantile), grouping_aes=[:color, :colour])

@testitem "geom_quantile" setup = [TidierPlotsSetup] begin
    rng = MersenneTwister(1)
    x, noise = 10 .* rand(rng, 41) .+ 1000, randn(rng, 41)
    y = 3 .+ 2 .* x .+ noise
    loss(a, b, q) = sum(e -> e * (q - (e < 0)), y .- a .- b .* x)
    for q in (0.1, 0.5, 0.75)
        # the best line goes through two of the points
        best = minimum(loss(y[i] - b * x[i], b, q) for i in 1:41 for j in 1:i-1 for b in ((y[i] - y[j]) / (x[i] - x[j]),))
        @test loss(TidierPlots.quantile_line(x, y, q)..., q) ≈ best rtol = 1e-6
    end
    @test collect(TidierPlots.quantile_line([1.0, 2, 3], [2.0, 4, 6], 0.5)) ≈ [0, 2] atol = 1e-6
    @test TidierPlots.quantile_line([1.0, 1, 1], [1.0, 2, 3], 0.5) == (2, 0)
    @test_throws ArgumentError TidierPlots.quantile_line(x, y, 1.5)

    p = ggplot(penguins, @aes(x = bill_length_mm, y = body_mass_g))
    lines(p) = TidierPlots.as_GridLayout(p).content[1][2].plots
    @test length(lines(p + geom_quantile())) == 3
    q = p + geom_quantile(@aes(color = species), quantiles=[0.1, 0.9], linewidth=3)
    plots = TidierPlots.as_GridLayout(q).content[1][2].content[1][2].plots
    @test length(plots) == 6
    @test length(unique(string(l.kwargs[:color]) for l in plots)) == 3
    @test plot_will_render(q + facet_wrap(:island))
end
