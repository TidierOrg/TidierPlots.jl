# what coords do to the axes: no margins, reversed directions, and transformations after the statistics

const _expand_sides = (:top, :left, :bottom, :right)

# which sides have a margin, or nothing if this is up to the scales
function expand_sides(expand)
    isnothing(expand) && return nothing
    expand isa Bool && return NamedTuple{_expand_sides}(ntuple(_ -> expand, 4))
    if expand isa Union{NamedTuple,AbstractDict,Pair}
        given = Dict{Symbol,Bool}(Symbol(k) => v for (k, v) in pairs(expand isa Pair ? Dict(expand) : expand))
        issubset(keys(given), _expand_sides) || throw(ArgumentError("The names of expand should be top, left, bottom and right"))
        return NamedTuple{_expand_sides}(Tuple(get(given, s, true) for s in _expand_sides))
    elseif expand isa Union{Tuple,AbstractVector} && !isempty(expand) && all(v -> v isa Bool, expand)
        return NamedTuple{_expand_sides}(ntuple(i -> expand[mod1(i, length(expand))], 4))
    end
    throw(ArgumentError("expand should be true, false, or one of them for each side, such as (left = false,)"))
end

function reverse_axes(reverse)
    string(reverse) in ("none", "x", "y", "xy") || throw(ArgumentError("reverse should be \"none\", \"x\", \"y\" or \"xy\", not \"$reverse\""))
    return string(reverse)
end

function check_clip(clip)
    string(clip) in ("on", "off") || throw(ArgumentError("clip should be \"on\" or \"off\", not \"$clip\""))
    string(clip) == "off" && @warn "Makie always cuts plots off at the edge of a panel, so clip = \"off\" does nothing." maxlog = 1
    return nothing
end

function apply_coord!(axis_options, coord::CoordOptions)
    if !isnothing(coord.expand)
        e = coord.expand
        for (key, low, high) in ((:xautolimitmargin, e.left, e.right), (:yautolimitmargin, e.bottom, e.top))
            # the names of sides are the ones on the page
            coord.flip && ((key, low, high) = key == :xautolimitmargin ? (key, e.bottom, e.top) : (key, e.left, e.right))
            old = get(axis_options, key, (0.05, 0.05))
            axis_options[key] = (low ? old[1] : 0.0, high ? old[2] : 0.0)
        end
    end
    for (letter, key) in (('x', :xreversed), ('y', :yreversed))
        letter in coord.reverse && coord.reverse != "none" && (axis_options[key] = !get(axis_options, key, false))
    end
    for (f, name) in zip(coord.transform, ("x", "y"))
        f === identity && continue
        f === :reverse ? (axis_options[Symbol(name, :reversed)] = !get(axis_options, Symbol(name, :reversed), false)) : (axis_options[Symbol(name, :scale)] = f)
    end
    return axis_options
end

"""
    coord_transform(; x = "identity", y = "identity", xlim = nothing, ylim = nothing, expand = nothing, reverse = "none")
    coord_transform(plot::GGPlot; ...)

Transform the axes after statistics are calculated. For example, a straight line from `geom_smooth(method = "lm")` becomes a curve. A
transformation of a scale, such as [`scale_x_log10`](@ref scale_x_continuous), is done before statistics.

# Arguments

- `x`, `y`: "log10", "log2", "log", "sqrt", "logit", "pseudo_log", "symlog10", "reverse", or a function that Makie can use as a scale
- `xlim`, `ylim`, `expand`, `reverse`: see [`coord_cartesian`](@ref)

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point() + geom_smooth(method = "lm")

p + coord_transform(x = "log10")
p + scale_x_log10()
```
"""
function coord_transform(; x="identity", y="identity", xlim=nothing, ylim=nothing, expand=nothing, reverse="none", clip="on")
    check_clip(clip)
    transformation(t) = string(t) == "reverse" ? :reverse : to_transformation(t)
    return _coord(; transform=(transformation(x), transformation(y)), xlim=_limit(xlim), ylim=_limit(ylim), expand=expand_sides(expand), reverse=reverse_axes(reverse))
end
coord_transform(plot::GGPlot; kwargs...) = plot + coord_transform(; kwargs...)

"""
Internal function. Straight lines in the units of the data are curves on transformed axes, and get more points for this.
"""
function curve_layer(l::LayerSpec, scales, ranges)
    l.visual in (:Lines, :LineSegments, :ABLines, :Poly) || return [l]
    between(a, b, f) = f === identity || a == b ? Float64[] : (back = Makie.inverse_transform(f); isnothing(back) ? Float64[] :
        [(v - a) / (b - a) for v in back.(range(f(a), f(b); length=52)[2:end-1])])
    function curved(points; closed=false)
        out = Point2d[]
        n = length(points)
        for i in 1:n
            p, q = points[i], points[mod1(i + 1, n)]
            push!(out, p)
            (i == n && !closed || !all(isfinite, p) || !all(isfinite, q)) && continue
            ok(f, v) = f === identity || Makie.defined_interval(f) == Makie.OpenInterval(-Inf, Inf) || v > 0
            all(ok(f, v) for (f, a, b) in ((scales[1], p[1], q[1]), (scales[2], p[2], q[2])) for v in (a, b)) || continue
            p[1] == q[1] || p[2] == q[2] || append!(out, [p + (q - p) * t for t in sort!([between(p[1], q[1], scales[1]); between(p[2], q[2], scales[2])])])
        end
        return out
    end
    return map(simplify_layer(l, ranges)) do s
        if s.visual == :Poly
            return LayerSpec(:Poly, Any[[Makie.Polygon(curved(p.exterior; closed=true), [curved(r; closed=true) for r in p.interiors]) for p in s.args[1]]], s.kwargs)
        end
        # the color of a line that changes stays with its corners
        any(v -> v isa AbstractVector && length(v) == length(s.args[1]), values(s.kwargs)) && return s
        points = curved(Point2d.(s.args[1], s.args[2]))
        return LayerSpec(:Lines, Any[first.(points), last.(points)], s.kwargs)
    end
end

# issue 256
@testitem "options of coords" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p)).kwargs
    plots(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    p = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point()

    @test axis(p + coord_cartesian(expand=false))[:xautolimitmargin] == (0, 0)
    one = axis(p + coord_cartesian(expand=(left=false,)))
    @test one[:xautolimitmargin] == (0, 0.05) && one[:yautolimitmargin] == (0.05, 0.05)
    @test axis(p + coord_flip(expand=(left=false,)))[:xautolimitmargin] == (0, 0.05)
    @test axis(p + coord_cartesian(expand=[true, false]))[:yautolimitmargin] == (0.05, 0.05)
    @test axis(p + coord_fixed(expand=[true, false]))[:xautolimitmargin] == (0, 0)
    @test_throws ArgumentError coord_cartesian(expand=3)
    @test_throws ArgumentError coord_cartesian(expand=(nope=true,))

    @test axis(p + coord_cartesian(reverse="x"))[:xreversed]
    @test !axis(p + coord_cartesian(reverse="xy") + scale_x_reverse())[:xreversed]
    @test axis(p + coord_cartesian(reverse="xy") + scale_x_reverse())[:yreversed]
    @test_throws ArgumentError coord_cartesian(reverse="z")
    @test haskey(axis(p + coord_cartesian(ratio=100)), :aspect)
    @test_logs (:warn, r"clip") match_mode = :any coord_cartesian(clip="off")
    @test_throws ArgumentError coord_cartesian(clip="nope")

    # before and after the statistics
    line(q) = only(plots(q)).args
    s = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_smooth(method="lm", se=false)
    after, before, plain = line(s + coord_transform(x="log10")), line(s + scale_x_log10()), line(s)
    slopes(a, f) = extrema(diff(a[2]) ./ diff(f.(a[1])))
    @test isapprox(slopes(after, identity)...; rtol=1e-3) && !isapprox(slopes(after, log10)...; rtol=1e-3)
    @test isapprox(slopes(before, log10)...; rtol=1e-3)
    @test axis(s + coord_transform(x="log10"))[:xscale] == log10 == axis(s + scale_x_log10())[:xscale]
    @test axis(s + coord_transform(y="reverse"))[:yreversed]
    curve = plots(p + geom_abline(intercept=0, slope=0.01) + coord_transform(x="log10"))[end]
    @test curve.type == :Lines && length(curve.args[1]) > 50
    @test plot_will_render(p + geom_abline(intercept=0, slope=0.01) + coord_transform(x="log10", y="sqrt"))
    @test plot_will_render(ggplot(penguins, @aes(body_mass_g)) + geom_histogram() + coord_transform(x="sqrt"))
    @test_throws ArgumentError coord_transform(x="nope")

    # statistics on the scale
    df = DataFrame(g=fill("a", 7), v=[1.0, 10, 100, 1000, 10000, 1e9, 20])
    box = plots(ggplot(df, @aes(g, v)) + geom_boxplot() + scale_y_log10())
    @test [b.type for b in box] == [:Poly, :LineSegments, :LineSegments, :Scatter]
    @test extrema(last.(box[1].args[1][1].exterior))[1] ≈ 10^((1 + log10(20)) / 2)
    @test box[4].args[2] ≈ [1e9]
    for extra in (identity, coord_polar, coord_flip, q -> q + coord_transform(y="log10"), q -> q + scale_y_log10(), q -> q + scale_y_log10() + coord_flip())
        @test plot_will_render(ggplot(penguins, @aes(species, body_mass_g, fill = species)) + geom_boxplot(notch=true, staplewidth=0.5) |> extra)
        @test plot_will_render(ggplot(penguins, @aes(species, body_mass_g)) + geom_boxplot(varwidth=true) |> extra)
    end
    cells = only(plots(ggplot(df, @aes(v, v)) + geom_bin_2d(bins=3) + scale_x_log10() + scale_y_log10())).args[1]
    @test all(isapprox(3), [log10(maximum(c)[1]) - log10(minimum(c)[1]) for c in cells])
    log_log = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + scale_x_log10() + scale_y_log10()
    @test plot_will_render(log_log + geom_hex(bins=10)) && plot_will_render(log_log + geom_bin_2d(bins=10))
    q = plots(log_log + geom_quantile(method="rqss", quantiles=[0.5]))
    @test q[1].args[1][2] / q[1].args[1][1] ≈ q[1].args[1][3] / q[1].args[1][2]
end
