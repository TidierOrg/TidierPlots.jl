Base.@kwdef struct CoordOptions
    kind::Symbol = :cartesian # :cartesian or :polar
    flip::Bool = false
    ratio::Union{Nothing,Real} = nothing
    xlim::Union{Nothing,Tuple} = nothing
    ylim::Union{Nothing,Tuple} = nothing
    theta::Symbol = :x
end

_coord(; kwargs...) = AxisOptions(Dict{Symbol,Any}(:coord => CoordOptions(; kwargs...)), Dict(), Dict())

_limit(::Nothing) = nothing
_limit(v) = (v[1], v[2])

"""
    coord_cartesian(; xlim = nothing, ylim = nothing)
    coord_cartesian(plot::GGPlot; ...)

Zoom in on part of the plot. All of the data is still used to calculate smooths, bins, and so
on. Either end of a limit can be `nothing` to leave it automatic.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_point() + coord_cartesian(xlim = (40, 50))
```
"""
coord_cartesian(; xlim=nothing, ylim=nothing) = _coord(xlim=_limit(xlim), ylim=_limit(ylim))

"""
    coord_flip(; xlim = nothing, ylim = nothing)
    coord_flip(plot::GGPlot; ...)

Swap the axes, so that `x` is drawn vertically and `y` is drawn horizontally.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species)) + geom_bar() + coord_flip()
```
"""
coord_flip(; xlim=nothing, ylim=nothing) = _coord(flip=true, xlim=_limit(xlim), ylim=_limit(ylim))

"""
    coord_fixed(; ratio = 1, xlim = nothing, ylim = nothing)
    coord_equal(; ...)

Fix the length of one `y` unit relative to one `x` unit.
"""
coord_fixed(; ratio=1, xlim=nothing, ylim=nothing) = _coord(ratio=ratio, xlim=_limit(xlim), ylim=_limit(ylim))
coord_equal = coord_fixed

"""
    coord_polar(; theta = "x")
    coord_polar(plot::GGPlot; theta = "x")

Draw the plot in polar coordinates, with the aesthetic named by `theta` as the angle. Angles
start at the top and run clockwise.

Points, lines, bars, areas, tiles, rectangles, segments, and text are supported.

# Examples

```julia
df = DataFrame(part = ["a", "b", "c"], n = [3, 5, 2]);
# a pie chart is one stacked bar with y as the angle
ggplot(df, @aes(x = "", y = n, fill = part)) + geom_col(width = 1) + coord_polar(theta = "y")
```
"""
function coord_polar(; theta="x")
    Symbol(theta) in (:x, :y) || throw(ArgumentError("theta should be \"x\" or \"y\", not $theta"))
    return _coord(kind=:polar, theta=Symbol(theta))
end

for f in (:coord_cartesian, :coord_flip, :coord_fixed, :coord_polar)
    @eval $f(plot::GGPlot; kwargs...) = plot + $f(; kwargs...)
end

# one drawn layer in one facet, before it becomes a Makie PlotSpec
struct LayerSpec
    visual::Symbol
    args::Vector{Any}
    kwargs::Dict{Symbol,Any}
end

_makie(l::LayerSpec) = Makie.PlotSpec(l.visual, l.args...; l.kwargs...)

_swap(p::Point2) = Point2(p[2], p[1])
_swap(r::Rect2) = Rect2(r.origin[2], r.origin[1], r.widths[2], r.widths[1])
_swap(p::Makie.Polygon) = Makie.Polygon(_swap(p.exterior), [_swap(r) for r in p.interiors])
_swap(v::AbstractVector) = _swap.(v)

_rename(d, ps...) = (names = Dict(ps...); Dict{Symbol,Any}(get(names, k, k) => v for (k, v) in d))

function flip_layer(l::LayerSpec)
    v, a, k = l.visual, copy(l.args), copy(l.kwargs)
    if v == :BarPlot
        k[:direction] = Symbol(get(k, :direction, :y)) == :y ? :x : :y
    elseif v in (:Rangebars, :Density)
        k[:direction] = Symbol(get(k, :direction, v == :Density ? :x : :y)) == :y ? :x : :y
    elseif v == :Band
        k[:direction] = Symbol(get(k, :direction, :x)) == :x ? :y : :x
    elseif v in (:BoxPlot, :Violin, :RainClouds)
        k[:orientation] = Symbol(get(k, :orientation, :vertical)) == :vertical ? :horizontal : :vertical
    elseif v == :HLines
        v = :VLines
        k = _rename(k, :xmin => :ymin, :xmax => :ymax)
    elseif v == :VLines
        v = :HLines
        k = _rename(k, :ymin => :xmin, :ymax => :xmax)
    elseif v == :HSpan
        v = :VSpan
        k = _rename(k, :xmin => :ymin, :xmax => :ymax)
    elseif v == :VSpan
        v = :HSpan
        k = _rename(k, :ymin => :xmin, :ymax => :xmax)
    elseif v in (:Arrows2D, :Bracket)
        a = Any[a[2], a[1], a[4], a[3]]
    elseif v == :DotStacks
        a = Any[a[2], a[1]]
        k[:binaxis] = k[:binaxis] == "x" ? "y" : "x"
    elseif v in (:Heatmap, :Image)
        a = Any[a[2], a[1], a[3] isa AbstractMatrix ? permutedims(a[3]) : a[3]]
    elseif v == :Poly
        a = Any[_swap(x) for x in a]
    elseif v == :ABLines
        # x = a + b * y is y = (x - a) / b
        a = Any[-a[1] ./ a[2], 1 ./ a[2]]
    elseif v == :Stairs
        # Stairs always steps along x, so draw the corners instead
        xs, ys = _stair_corners(a[1], a[2], Symbol(pop!(k, :step, :pre)))
        v, a = :Lines, Any[ys, xs]
        filter!(p -> p.first in accepted_options_by_type(:Lines), k)
    else
        length(a) >= 2 && ((a[1], a[2]) = (a[2], a[1]))
    end
    return LayerSpec(v, a, k)
end

function _stair_corners(x, y, step)
    xs, ys = Float64[x[1]], Float64[y[1]]
    for i in 2:length(x)
        if step == :pre
            append!(xs, (x[i-1], x[i])); append!(ys, (y[i], y[i]))
        elseif step == :post
            append!(xs, (x[i], x[i])); append!(ys, (y[i-1], y[i]))
        else
            m = (x[i-1] + x[i]) / 2
            append!(xs, (m, m, x[i])); append!(ys, (y[i-1], y[i], y[i]))
        end
    end
    return xs, ys
end

# options that belong to one axis, and move with it when the plot is flipped
const _axis_pairs = [(Symbol("x" * s), Symbol("y" * s)) for s in ("label", "ticks", "scale", "reversed", "tickformat",
    "minorticks", "gridvisible", "minorgridvisible", "ticksvisible", "ticklabelsvisible", "autolimitmargin",
    "minorticksvisible", "ticklabelrotation", "trimspine", "_labels")]

function flip_options!(opt::Dict)
    for (x, y) in _axis_pairs
        ox, oy = pop!(opt, x, nothing), pop!(opt, y, nothing)
        isnothing(ox) || (opt[y] = ox)
        isnothing(oy) || (opt[x] = oy)
    end
    if get(opt, :limits, nothing) isa Tuple
        opt[:limits] = reverse(opt[:limits])
    end
    px, py = pop!(opt, :xaxisposition, nothing), pop!(opt, :yaxisposition, nothing)
    isnothing(px) || (opt[:yaxisposition] = px == :top ? :right : :left)
    isnothing(py) || (opt[:xaxisposition] = py == :right ? :top : :bottom)
    return opt
end

# ---- polar coordinates -------------------------------------------------------------------

# bars as rectangles (left, right, bottom, top), with stacking and dodging worked out
function bar_rectangles(l::LayerSpec)
    x, y = Float64.(l.args[1]), Float64.(l.args[2])
    k = l.kwargs
    w = get(k, :width, nothing)
    w = (w isa Real ? w : resolution(x)) * (1 - get(k, :gap, 0.2))
    lo, hi = zeros(length(y)), copy(y)
    if haskey(k, :stack)
        tops = Dict{Tuple{Float64,Bool},Float64}()
        for i in sortperm(k[:stack])
            key = (x[i], y[i] >= 0)
            lo[i] = get(tops, key, 0.0)
            hi[i] = lo[i] + y[i]
            tops[key] = hi[i]
        end
    end
    left = x .- w / 2
    each = w
    if haskey(k, :dodge)
        each = w / get(k, :n_dodge, maximum(k[:dodge]))
        left = left .+ each .* (k[:dodge] .- 1)
    end
    return [(left[i], left[i] + each, lo[i], hi[i]) for i in eachindex(x)]
end

# every polar layer as (visual, x values, y values, kwargs), one entry per shape
function polar_shapes(l::LayerSpec)
    pick(v, i, n) = v isa AbstractVector && length(v) == n ? v[i] : v
    function outline(x0, x1, y0, y1; n=60)
        t = range(0, 1; length=n)
        xs = vcat(x0 .+ (x1 - x0) .* t, fill(x1, n), x1 .- (x1 - x0) .* t, fill(x0, n))
        ys = vcat(fill(y0, n), y0 .+ (y1 - y0) .* t, fill(y1, n), y1 .- (y1 - y0) .* t)
        return xs, ys
    end
    keep(v, k) = Dict{Symbol,Any}(p for p in k if p.first in accepted_options_by_type(v))
    if l.visual == :BarPlot || (l.visual == :Poly && l.args[1] isa AbstractVector{<:Rect2})
        rects = l.visual == :BarPlot ? bar_rectangles(l) :
                [(r.origin[1], r.origin[1] + r.widths[1], r.origin[2], r.origin[2] + r.widths[2]) for r in l.args[1]]
        n = length(rects)
        return map(1:n) do i
            k = Dict{Symbol,Any}(p.first => pick(p.second, i, n) for p in keep(:Poly, l.kwargs))
            (:Poly, outline(rects[i]...)..., k)
        end
    elseif l.visual == :Poly && !(l.args[1] isa AbstractVector{<:Makie.Polygon})
        # a single polygon. Its edges are curved
        points = l.args[1]
        xs, ys = Float64[], Float64[]
        for (p, q) in zip(points, vcat(points[2:end], points[1:1])), t in range(0, 1; length=41)[1:end-1]
            push!(xs, p[1] + t * (q[1] - p[1]))
            push!(ys, p[2] + t * (q[2] - p[2]))
        end
        return [(:Poly, xs, ys, l.kwargs)]
    elseif l.visual == :Band
        x, lo, hi = l.args
        return [(:Poly, vcat(x, reverse(x)), vcat(lo, reverse(hi)), keep(:Poly, l.kwargs))]
    elseif l.visual == :Lines
        # follow the curve between points, as ggplot2 does
        x, y = l.args
        k = l.kwargs
        get(k, :color, nothing) isa AbstractVector && return [(:Lines, x, y, k)]
        xs, ys = Float64[x[1]], Float64[y[1]]
        for i in 2:length(x), t in range(0, 1; length=21)[2:end]
            push!(xs, x[i-1] + t * (x[i] - x[i-1]))
            push!(ys, y[i-1] + t * (y[i] - y[i-1]))
        end
        return [(:Lines, xs, ys, k)]
    elseif l.visual in (:Scatter, :Text, :TextLabel, :LineSegments, :ArrowPath)
        return [(l.visual, l.args[1], l.args[2], l.kwargs)]
    end
    throw(ArgumentError("coord_polar does not support this geom (drawn with $(l.visual))"))
end

# Draws the circular axis on an ordinary one, which works in every kind of layout. Everything is
# scaled so that the largest radius is 1
function polar_axis(layers::Vector{LayerSpec}, coord::CoordOptions, opt::Dict, ranges, look)
    is_x = coord.theta == :x
    (t0, t1), (r0, r1) = is_x ? ranges : reverse(ranges)
    place(theta, r) = Point2f(r * sin(theta), r * cos(theta)) # clockwise, from the top
    angle(v) = 2π * (v - t0) / (t1 - t0)
    radius(v) = clamp((v - r0) / (r1 - r0), 0, 1)
    circle(r) = [place(t, r) for t in range(0, 2π; length=181)]

    function ticks(key, lo, hi)
        given = get(opt, key, nothing)
        given isa Tuple && return collect(given[1]), string.(given[2])
        given isa AbstractVector{<:Real} && return given, string.(given)
        return Makie.get_ticks(something(given, Makie.WilkinsonTicks(5)), identity,
            get(opt, Symbol(string(key)[1:1] * "tickformat"), Makie.automatic), lo, hi)
    end
    tv, tl = ticks(is_x ? :xticks : :yticks, t0, t1)
    rv, rl = ticks(is_x ? :yticks : :xticks, r0, r1)
    # the first and last angle are the same place
    near(a, b, span) = abs(a - b) < 1e-6 * span
    st, sr = t1 - t0, r1 - r0
    shown_t = [i for i in eachindex(tv) if t0 - 1e-6st <= tv[i] <= t1 + 1e-6st &&
               !(near(tv[i], t1, st) && any(v -> near(v, t0, st), tv))]
    shown_r = [i for i in eachindex(rv) if r0 - 1e-6sr <= rv[i] <= r1 + 1e-6sr]

    grid = (; color=look(:xgridcolor, RGBA(0, 0, 0, 0.12)), linewidth=look(:xgridwidth, 1))
    text = (; fontsize=look(:xticklabelsize, 14), color=look(:xticklabelcolor, :black))
    plots = Makie.PlotSpec[Makie.PlotSpec(:Poly, circle(1); color=look(:backgroundcolor, :white))]
    for i in shown_r
        push!(plots, Makie.PlotSpec(:Lines, circle(radius(rv[i])); grid...))
    end
    for i in shown_t
        push!(plots, Makie.PlotSpec(:Lines, [Point2f(0, 0), place(angle(tv[i]), 1)]; grid...))
    end
    for l in layers, (v, x, y, k) in polar_shapes(l)
        theta, r = is_x ? (x, y) : (y, x)
        push!(plots, Makie.PlotSpec(v, place.(angle.(theta), radius.(r)); k...))
    end
    for i in shown_t
        a = angle(tv[i])
        push!(plots, Makie.PlotSpec(:Text, [place(a, 1.04)]; text=[tl[i]],
            align=((1 - sin(a)) / 2, (1 - cos(a)) / 2), text...))
    end
    for i in shown_r
        push!(plots, Makie.PlotSpec(:Text, [place(0, radius(rv[i]))]; text=[rl[i]],
            align=(:right, :center), offset=(-4, 0), text...))
    end

    labels = Dict{Symbol,Any}(k => v for (k, v) in opt if k in (:xlabel, :ylabel) || startswith(string(k), "title") || startswith(string(k), "subtitle"))
    !is_x && ((labels[:xlabel], labels[:ylabel]) = (get(labels, :ylabel, ""), get(labels, :xlabel, "")))
    return Makie.SpecApi.Axis(; plots=plots, aspect=DataAspect(), limits=((-1.3, 1.3), (-1.2, 1.2)),
        backgroundcolor=:transparent, topspinevisible=false, bottomspinevisible=false,
        leftspinevisible=false, rightspinevisible=false,
        xticksvisible=false, yticksvisible=false, xticklabelsvisible=false, yticklabelsvisible=false,
        xgridvisible=false, ygridvisible=false, xminorgridvisible=false, yminorgridvisible=false,
        labels...)
end

# data range of the drawn layers in x and y
function drawn_ranges(layers, opt::Dict)
    xs, ys = Float64[], Float64[]
    disc_x = haskey(opt, :xticks) && opt[:xticks] isa Tuple && last(opt[:xticks]) isa AbstractVector{<:AbstractString}
    disc_y = haskey(opt, :yticks) && opt[:yticks] isa Tuple && last(opt[:yticks]) isa AbstractVector{<:AbstractString}
    for l in layers, (_, x, y, _) in polar_shapes(l)
        append!(xs, x)
        append!(ys, y)
    end
    function span(v, disc, ticks)
        isempty(v) && return (0.0, 1.0)
        lo, hi = extrema(filter(isfinite, v))
        if disc
            lo, hi = min(lo, minimum(ticks) - 0.5), max(hi, maximum(ticks) + 0.5)
        end
        return lo == hi ? (lo - 0.5, hi + 0.5) : (lo, hi)
    end
    return span(xs, disc_x, disc_x ? first(opt[:xticks]) : []), span(ys, disc_y, disc_y ? first(opt[:yticks]) : [])
end

@testitem "coords" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point()
    swapped = ggplot(penguins, @aes(x = bill_depth_mm, y = bill_length_mm)) + geom_point()
    @test plot_images_equal(p + coord_flip(), swapped)
    @test plot_images_equal(coord_flip(p), swapped)
    @test plot_images_equal(p + coord_cartesian(xlim=(30, 60)), p + lims(x=(30, 60)))

    # every geom that can be flipped still renders
    df = DataFrame(g=["a", "b", "c"], v=[1.0, 3.0, 2.0], lo=[0.5, 2.0, 1.5], hi=[2.0, 4.0, 2.5])
    base = ggplot(df, aes(x=:g, y=:v, ymin=:lo, ymax=:hi)) + coord_flip()
    for g in (geom_col(), geom_errorbar(width=0.4), geom_pointrange(), geom_crossbar(), geom_line(), geom_step())
        @test plot_will_render(base + g)
    end
    @test plot_will_render(ggplot(penguins, @aes(x = species, y = bill_length_mm)) + geom_boxplot() + coord_flip())
    @test plot_will_render(p + coord_fixed(ratio=2))

    f = TidierPlots.flip_options!(Dict{Symbol,Any}(:xlabel => "a", :limits => ((1, 2), nothing)))
    @test f[:ylabel] == "a"
    @test f[:limits] == (nothing, (1, 2))

    @test TidierPlots._stair_corners([1, 2], [5, 6], :post) == ([1, 2, 2], [5, 5, 6])

    @test plot_will_render(ggplot(df, aes(x=:g, y=:v, fill=:g)) + geom_col() + coord_polar())
    @test plot_will_render(ggplot(df, aes(x=:v, y=:hi)) + geom_point() + geom_line() + coord_polar(theta="y"))
    @test_throws ArgumentError coord_polar(theta="z")
    @test_throws ArgumentError TidierPlots.draw_ggplot(
        ggplot(penguins, @aes(x = species, y = bill_length_mm)) + geom_violin() + coord_polar())
end


@testitem "limits with an open end" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = species, y = body_mass_g))
    for l in ((3000, nothing), (nothing, 5000))
        @test plot_will_render(p + geom_boxplot() + coord_flip(ylim=l))
        @test plot_will_render(p + geom_point() + coord_cartesian(ylim=l))
    end
    @test TidierPlots.close_limits((3000, nothing), [2000.0, 6000]) == (3000, 6200)
    @test TidierPlots.close_limits((nothing, 5), [2.0, 6]) == (nothing, 5)
end
