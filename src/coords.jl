Base.@kwdef struct PolarOptions
    start::Float64 = 0.0 # clockwise from the top
    stop::Float64 = 2π
    direction::Int = 1
    inner::Float64 = 0.0
    rotate::Bool = false
    r_axis::Any = true # true, false or a place on the other axis
end

Base.@kwdef struct CoordOptions
    kind::Symbol = :cartesian # :cartesian, :polar, :map or :sf
    flip::Bool = false
    ratio::Union{Nothing,Real,Symbol} = nothing # :map is the ratio in the middle of a map
    xlim::Union{Nothing,Tuple} = nothing
    ylim::Union{Nothing,Tuple} = nothing
    theta::Symbol = :x
    projection::Any = nothing
    expand::Any = nothing # which sides have a margin
    reverse::String = "none"
    transform::Tuple = (identity, identity) # after the statistics
    polar::PolarOptions = PolarOptions()
    crs::Union{Nothing,String} = nothing
    default_crs::Union{Nothing,String} = nothing
    datum::Union{Nothing,String} = nothing
end

_coord(; kwargs...) = AxisOptions(Dict{Symbol,Any}(:coord => CoordOptions(; kwargs...)), Dict(), Dict())

_limit(::Nothing) = nothing
_limit(v) = (v[1], v[2])

"""
    coord_cartesian(; xlim = nothing, ylim = nothing, expand = nothing, reverse = "none", ratio = nothing)
    coord_cartesian(plot::GGPlot; ...)

Zoom in on part of the plot. All of the data is still used to calculate smooths, bins, and so
on. Either end of a limit can be `nothing` to leave it automatic.

# Arguments

- `xlim`, `ylim`: limits, which are exact
- `expand`: `false` removes the space between the data and the edges of the plot. Use names for some sides, such as
  `(left = false, bottom = false)`, or a vector for the top, left, bottom and right
- `reverse`: "x", "y" or "xy" reverses the direction of axes
- `ratio`: the length of one `y` unit relative to one `x` unit, as in [`coord_fixed`](@ref)
- `clip`: only "on". Makie can't draw outside of the panels

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_point() + coord_cartesian(xlim = (40, 50))
```
"""
function coord_cartesian(; xlim=nothing, ylim=nothing, expand=nothing, reverse="none", ratio=nothing, clip="on")
    check_clip(clip)
    return _coord(; xlim=_limit(xlim), ylim=_limit(ylim), expand=expand_sides(expand), reverse=reverse_axes(reverse), ratio)
end

"""
    coord_flip(; xlim = nothing, ylim = nothing, expand = nothing, reverse = "none")
    coord_flip(plot::GGPlot; ...)

Swap the axes, so that `x` is drawn vertically and `y` is drawn horizontally. See [`coord_cartesian`](@ref) for the arguments. The names of
the sides in `expand` are the ones after the axes are swapped.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species)) + geom_bar() + coord_flip()
```
"""
function coord_flip(; xlim=nothing, ylim=nothing, expand=nothing, reverse="none", clip="on")
    check_clip(clip)
    return _coord(; flip=true, xlim=_limit(xlim), ylim=_limit(ylim), expand=expand_sides(expand), reverse=reverse_axes(reverse))
end

"""
    coord_fixed(; ratio = 1, xlim = nothing, ylim = nothing, expand = nothing, reverse = "none")
    coord_equal(; ...)

Fix the length of one `y` unit relative to one `x` unit.
"""
coord_fixed(; ratio=1, kwargs...) = coord_cartesian(; ratio, kwargs...)
coord_equal = coord_fixed

for f in (:coord_cartesian, :coord_flip, :coord_fixed)
    @eval $f(plot::GGPlot; kwargs...) = plot + $f(; kwargs...)
end

# one drawn layer in one facet, before it becomes a Makie PlotSpec
struct LayerSpec
    visual::Symbol
    args::Vector{Any}
    kwargs::Dict{Symbol,Any}
end

_makie(l::LayerSpec) = Makie.PlotSpec(l.visual, l.args...; l.kwargs...)

# Makie can't change the width within a line, so every part is a line of its own
function split_widths(l::LayerSpec)
    width = get(l.kwargs, :linewidth, nothing)
    l.visual == :Lines && width isa AbstractVector || return l
    x, y = l.args[1], l.args[2]
    n = length(x)
    length(width) == n && n > 1 || return l
    each(v) = [v[j] for i in 1:n-1 for j in (i, i + 1)]
    k = Dict{Symbol,Any}(a => a == :color && v isa AbstractVector && length(v) == n ? each(v) : v
                         for (a, v) in l.kwargs if a in accepted_options_by_type(:LineSegments))
    k[:linewidth] = [width[i] for i in 1:n-1 for _ in 1:2]
    get!(k, :linecap, :round)
    return LayerSpec(:LineSegments, Any[each(x), each(y)], k)
end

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
    w = (w isa Real ? w : value_spacing(x)) * (1 - get(k, :gap, 0.2))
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

# data range of the drawn layers in x and y
function drawn_ranges(layers, opt::Dict)
    xs, ys = Float64[], Float64[]
    disc_x = haskey(opt, :xticks) && opt[:xticks] isa Tuple && last(opt[:xticks]) isa AbstractVector{<:AbstractString}
    disc_y = haskey(opt, :yticks) && opt[:yticks] isa Tuple && last(opt[:yticks]) isa AbstractVector{<:AbstractString}
    for l in layers
        x, y = spec_ranges(l)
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
    @test plot_will_render(ggplot(penguins, @aes(x = species, y = bill_length_mm)) + geom_violin() + coord_polar())
    @test_throws "Dotplot layers" TidierPlots.draw_ggplot(ggplot(df, @aes(v)) + geom_dotplot(binwidth=1) + coord_polar())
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
