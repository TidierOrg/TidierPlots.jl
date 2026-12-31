# annotations, and other things whose place depends on the size of the panel

# the axis (1 for x, 2 for y) that each argument of a drawn layer is on
function argument_axes(l::LayerSpec)
    v, n = l.visual, length(l.args)
    v == :Annotation && return Int[]
    v == :OutsideRug && return [first(l.kwargs[:side]) in "tb" ? 1 : 2]
    v in (:VLines, :VSpan) && return fill(1, n)
    v in (:HLines, :HSpan) && return fill(2, n)
    if v in (:Rangebars, :Band)
        sideways = Symbol(get(l.kwargs, :direction, v == :Band ? :x : :y)) == (v == :Band ? :y : :x)
        return sideways ? [2, 1, 1] : [1, 2, 2]
    end
    v == :Bracket && return [1, 2, 1, 2]
    v == :ABLines && return Int[]
    return n >= 2 ? [1, 2] : Int[]
end

"""
Internal function. The numbers that a drawn layer covers on both axes.
"""
function spec_ranges(l::LayerSpec)
    out = (Float64[], Float64[])
    add(i, v) = append!(out[i], Float64[x for x in v if isfinite(x)])
    add_shape(p::Point2) = (add(1, p[1]); add(2, p[2]))
    add_shape(r::Rect2) = (add_shape(minimum(r)); add_shape(maximum(r)))
    add_shape(p::Makie.Polygon) = foreach(add_shape, p.exterior)
    add_shape(::Any) = nothing
    if l.visual == :BarPlot
        for (x0, x1, y0, y1) in bar_rectangles(l)
            turned = Symbol(get(l.kwargs, :direction, :y)) == :x
            add(turned ? 2 : 1, [x0, x1])
            add(turned ? 1 : 2, [y0, y1])
        end
        return out
    elseif l.visual == :Arrows2D
        add(1, [l.args[1]; l.args[1] .+ l.args[3]])
        add(2, [l.args[2]; l.args[2] .+ l.args[4]])
        return out
    elseif l.visual == :Annotation
        return out
    elseif length(l.args) == 1 && l.args[1] isa AbstractVector && !(eltype(l.args[1]) <: Number)
        foreach(add_shape, l.args[1])
        return out
    end
    for (v, i) in zip(l.args, argument_axes(l))
        numbers = v isa Union{Tuple,AbstractArray} ? collect(v) : [v]
        eltype(numbers) <: Real && add(i, numbers)
    end
    if l.visual in (:BoxPlot, :Violin, :RainClouds)
        half = maximum(get(l.kwargs, :width, 0.8)) / 2
        i = Symbol(get(l.kwargs, :orientation, :vertical)) == :horizontal ? 2 : 1
        isempty(out[i]) || append!(out[i], extrema(out[i]) .+ (-half, half))
    end
    return out
end

# the ends of an axis: its limits, or the data and a margin on the scale of the axis
function panel_range(data, limit, scale; margin=(0.05, 0.05))
    data = filter(isfinite, data)
    a, b = limit isa Union{Tuple,AbstractVector} && length(limit) == 2 ? limit : (nothing, nothing)
    f, inverse = scale_functions(Dict(:scales => Dict(:x => scale)), :x)
    lo, hi = isempty(data) ? (0.0, 1.0) : f.(extrema(data))
    lo, hi = minmax(lo, hi)
    below, above = lo == hi ? (0.5, 0.5) : Tuple(margin) .* (hi - lo)
    lo, hi = minmax(inverse(lo - below), inverse(hi + above))
    lo, hi = something(a, lo), something(b, hi)
    return lo < hi ? (lo, hi) : (hi, lo)
end

_is_infinite(x::Real) = isinf(x)
_is_infinite(p::Point2) = any(isinf, p)
_is_infinite(p::Makie.Polygon) = any(_is_infinite, p.exterior)
_is_infinite(v::AbstractVector) = any(_is_infinite, v)
_is_infinite(::Any) = false

has_infinite(l::LayerSpec) = l.visual != :Annotation && any(((v, _),) -> _is_infinite(v), zip(l.args, length(l.args) == 1 ? [0] : argument_axes(l)))

# infinite positions are the edges of the panel
function replace_infinite(l::LayerSpec, panel)
    end_(x, i) = isinf(x) ? (x < 0 ? panel[i][1] : panel[i][2]) : x
    move(p::Point2) = typeof(p)(end_(p[1], 1), end_(p[2], 2))
    move(p::Makie.Polygon) = Makie.Polygon(move.(p.exterior), [move.(r) for r in p.interiors])
    move(p) = p
    args = copy(l.args)
    if length(args) == 1 && args[1] isa AbstractVector && !(eltype(args[1]) <: Number)
        args[1] = move.(args[1])
    else
        for (k, i) in zip(eachindex(args), argument_axes(l))
            args[k] isa AbstractVector{<:Real} && (args[k] = [end_(x, i) for x in args[k]])
        end
    end
    return LayerSpec(l.visual, args, l.kwargs)
end

# an annotation is a layer without data. Its function gets the ranges and scales of the axes, and returns what is drawn: LayerSpecs, or an Inset
struct Inset
    content::Any
    x::Tuple{Float64,Float64}
    y::Tuple{Float64,Float64}
end

annotation_layer(name, draw) = build_geom(Dict{Symbol,Pair}(), Dict{Any,Any}("geom_name" => name, "annotation" => draw), String[], :Scatter)

"""
Internal function. Draws annotations, and replaces infinite positions. Returns the limits of panels, and what is placed above them.
"""
function finish_panels!(layers, data_ranges, axis_options, facets, coord)
    insets = Any[]
    limits = Dict{Any,Any}()
    any(l -> any(s -> s.visual in (:Annotation, :OutsideRug) || has_infinite(s), l), values(layers)) || return limits, insets
    scales = (get(axis_options, :xscale, identity), get(axis_options, :yscale, identity))
    given = get(axis_options, :limits, (nothing, nothing))
    free = isnothing(facets) ? (false, false) : (facets.free_x, facets.free_y)
    found = Dict(p => [spec_ranges(l) for l in panel] for (p, panel) in layers)
    everything(i, p) = reduce(vcat, [r[i] for (q, rs) in found if isnothing(p) || same_axis(facets, i, p, q) for r in rs]; init=Float64[])
    for (p, panel) in collect(layers)
        ends = Tuple(panel_range(free[i] ? everything(i, p) : [everything(i, nothing); data_ranges[i]], given[i], scales[i];
            margin=get(axis_options, (:xautolimitmargin, :yautolimitmargin)[i], (0.05, 0.05))) for i in 1:2)
        drawn = LayerSpec[]
        for l in panel
            if l.visual == :OutsideRug
                push!(insets, outside_rug(l, p, ends, scales, axis_options, coord))
                continue
            elseif l.visual != :Annotation
                push!(drawn, has_infinite(l) ? replace_infinite(l, ends) : l)
                continue
            end
            for item in l.args[1]((; x=ends[1], y=ends[2], xscale=scales[1], yscale=scales[2], flip=coord.flip, polar=coord.kind == :polar))
                item isa Inset ? push!(insets, p => inset_layout(item, ends, scales, axis_options, coord)) : push!(drawn, item)
            end
        end
        layers[p] = drawn
        limits[p] = ends
    end
    return limits, insets
end

# lines next to a panel are drawn in an axis of their own
function outside_rug(l::LayerSpec, p, ends, scales, axis_options, coord)
    coord.kind in (:polar, :map) && throw(ArgumentError("geom_rug(outside = true) can't be used with coord_polar or coord_map."))
    side, len = l.kwargs[:side]
    i = side in "tb" ? 1 : 2
    scale, reversed = scales[i], get(axis_options, (:xreversed, :yreversed)[i], false)
    coord.flip && (side = Dict('b' => 'l', 'l' => 'b', 't' => 'r', 'r' => 't')[side])
    is_x = side in "tb"
    lines = Makie.PlotSpec(is_x ? :VLines : :HLines, l.args[1]; (k => v for (k, v) in l.kwargs if k != :side)...)
    hidden = (Symbol(a, b) => false for a in "xy" for b in ("ticksvisible", "ticklabelsvisible", "gridvisible", "labelvisible", "minorticksvisible", "minorgridvisible"))
    place = is_x ? (; xscale=scale, xreversed=reversed, limits=(ends[1], (0, 1)), height=400 * len, valign=side == 'b' ? :top : :bottom) :
            (; yscale=scale, yreversed=reversed, limits=((0, 1), ends[2]), width=400 * len, halign=side == 'l' ? :right : :left)
    coord.flip && (place = merge(place, (; limits=is_x ? (ends[2], (0, 1)) : ((0, 1), ends[1]))))
    content = Makie.SpecApi.Axis(; plots=[lines], hidden..., (Symbol(s, "spinevisible") => false for s in ("top", "bottom", "left", "right"))...,
        backgroundcolor=:transparent, place...)
    where_ = Dict('b' => Makie.Bottom(), 't' => Makie.Top(), 'l' => Makie.Left(), 'r' => Makie.Right())[side]
    return (p..., where_) => content
end

# where an inset is inside of a panel, as fractions of its size
function inset_layout(item::Inset, ends, scales, axis_options, coord)
    function fractions(range_, i)
        f = scales[i]
        a, b = f.(ends[i])
        lo, hi = (isinf(range_[1]) ? 0.0 : (f(range_[1]) - a) / (b - a)), (isinf(range_[2]) ? 1.0 : (f(range_[2]) - a) / (b - a))
        lo, hi = clamp.(minmax(lo, hi), 0, 1)
        get(axis_options, (:xreversed, :yreversed)[i], false) && ((lo, hi) = (1 - hi, 1 - lo))
        hi - lo > 0.01 || throw(ArgumentError("The place of annotation_custom is outside of the plot."))
        return lo, hi
    end
    x, y = fractions(item.x, 1), fractions(item.y, 2)
    coord.flip && ((x, y) = (y, x))
    align((lo, hi)) = hi - lo >= 0.999 ? 0.5 : lo / (1 - (hi - lo))
    inside = Makie.SpecApi.GridLayout([(1, 1) => item.content]; alignmode=Makie.Outside())
    return Makie.SpecApi.GridLayout([(1, 1) => inside]; rowsizes=[Makie.Relative(y[2] - y[1])], colsizes=[Makie.Relative(x[2] - x[1])],
        halign=align(x), valign=align(y), tellwidth=false, tellheight=false)
end

const _annotation_positions = (:x, :y, :xmin, :xmax, :ymin, :ymax, :xend, :yend, :label, :angle, :radius)

"""
    annotate(geom; x, y, xmin, xmax, ymin, ymax, xend, yend, ...)
    annotate(plot::GGPlot, geom; ...)

Add a layer that is not based on a data frame, such as a label, an arrow or a rectangle.

# Arguments

- `geom`: the name of a geom, such as "text", "label", "rect", "segment", "curve", "point" or "pointrange"
- `x`, `y`, `xmin`, `xmax`, `ymin`, `ymax`, `xend`, `yend`, `label`: a number (or text), or a vector for more than one annotation.
  `-Inf` and `Inf` are the edges of the plot
- `...`: options of the geom, such as `color` or `alpha`

Annotations are not in the legend.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()

p + annotate("text", x = 55, y = 21, label = "Some text")
p + annotate("text", x = [35, 55], y = 21, label = ["a", "b"], color = "red", size = 24)
p + annotate("rect", xmin = 40, xmax = 45, ymin = -Inf, ymax = Inf, alpha = 0.2)
p + annotate("segment", x = 55, xend = 50, y = 20.5, yend = 19.5, color = "blue", arrow = arrow())
```
"""
function annotate(geom; kwargs...)
    given = Dict{Symbol,Any}(k => v for (k, v) in kwargs if k in _annotation_positions && !(string(geom) in ("text", "label") && k == :angle))
    isempty(setdiff(keys(given), (:label,))) && throw(ArgumentError("annotate needs positions, such as x and y."))
    lengths = unique(length(v) for v in values(given) if v isa AbstractVector && length(v) != 1)
    length(lengths) > 1 && throw(ArgumentError("The aesthetics of annotate should have one value or the same number of values, not $(join(sort(lengths), " and "))."))
    n = isempty(lengths) ? 1 : only(lengths)
    data = DataFrame([k => v isa AbstractVector ? (length(v) == 1 ? fill(only(v), n) : v) : fill(v, n) for (k, v) in given])
    options = Dict{Symbol,Any}(k => k in (:color, :colour, :fill) && v isa AbstractVector ? Makie.to_color.(v) : v
                               for (k, v) in kwargs if !haskey(given, k))
    aes = Aesthetics(Pair[], Dict{Symbol,Pair}(k => k => identity for k in keys(given)))
    return geom_by_name(geom)(data, aes; inherit_aes=false, show_legend=false, options...)
end
annotate(plot::GGPlot, geom; kwargs...) = plot + annotate(geom; kwargs...)

"""
    annotation_custom(content; xmin = -Inf, xmax = Inf, ymin = -Inf, ymax = Inf)
    annotation_custom(plot::GGPlot, content; ...)

Put another plot into a plot. `content` is a `ggplot`, several plots that are combined, or a layout or block of Makie's
`SpecApi`. Its place is given in the units of the data, and the default is the whole panel. It has no effect on the axes, and with
facets it is repeated in every panel. The place is not exact if the plot has a fixed aspect ratio.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()
bars = ggplot(penguins, @aes(x = species)) + geom_bar()

p + annotation_custom(bars, xmin = 49, xmax = 60, ymin = 13, ymax = 16)
```
"""
function annotation_custom(content; xmin=-Inf, xmax=Inf, ymin=-Inf, ymax=Inf)
    drawn = content isa GGPlot ? as_GridLayout(content) : content isa GGPlotGrid ? content.grid : content
    drawn isa Union{Makie.GridLayoutSpec,Makie.BlockSpec} ||
        throw(ArgumentError("annotation_custom needs a plot or a block of Makie.SpecApi, not a $(typeof(content)). Use annotation_raster for images."))
    return annotation_layer("annotation_custom", function (panel)
        panel.polar && throw(ArgumentError("annotation_custom can't be used with coord_polar."))
        [Inset(drawn, (xmin, xmax), (ymin, ymax))]
    end)
end
annotation_custom(plot::GGPlot, content; kwargs...) = plot + annotation_custom(content; kwargs...)

"""
    annotation_raster(image; xmin = -Inf, xmax = Inf, ymin = -Inf, ymax = Inf, interpolate = false)
    annotation_raster(plot::GGPlot, image; ...)

Draw an image. `image` is the path of a file, or a matrix of colors (or their names) whose first row is at the top. The place is
given in the units of the data, and the default is the whole panel. It has no effect on the axes.

# Examples

```julia
penguins = penguins_data();
rainbow = reshape(["red", "orange", "yellow", "green", "blue"], 1, 5);

ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) +
    annotation_raster(rainbow, interpolate = true) +
    geom_point()
```
"""
function annotation_raster(image; xmin=-Inf, xmax=Inf, ymin=-Inf, ymax=Inf, interpolate=false)
    pixels = image isa AbstractString ? Makie.FileIO.load(image) : image
    pixels isa AbstractMatrix || throw(ArgumentError("annotation_raster needs a matrix of colors or the path of a file, not a $(typeof(image))"))
    pixels = rotr90(RGBA{Float32}[Makie.to_color(c) for c in pixels])
    return annotation_layer("annotation_raster", function (panel)
        panel.polar && throw(ArgumentError("annotation_raster can't be used with coord_polar."))
        ends(a, b, (lo, hi)) = (isinf(a) ? lo : Float64(a), isinf(b) ? hi : Float64(b))
        [LayerSpec(:Image, Any[ends(xmin, xmax, panel.x), ends(ymin, ymax, panel.y), pixels], Dict{Symbol,Any}(:interpolate => interpolate))]
    end)
end
annotation_raster(plot::GGPlot, image; kwargs...) = plot + annotation_raster(image; kwargs...)

"""
    annotation_logticks(; base = 10, sides = "bl", short = 0.01, mid = 0.02, long = 0.03, color = "black", ...)
    annotation_logticks(plot::GGPlot; ...)

Draw tick marks for an axis with a logarithmic scale: long ones for powers of the base, shorter ones halfway, and short ones for the
numbers in between.

# Arguments

- `base`: of the logarithm
- `sides`: any of "t", "r", "b" and "l"
- `short`, `mid`, `long`: the lengths, as a fraction of the size of the panel. Negative numbers don't work, since ticks are inside of the
  panel. For ticks outside of it, use [`guide_axis_logticks`](@ref guide_axis)
- `color` / `colour`, `linewidth`, `linetype`, `alpha`

On an axis without a logarithmic scale, the data are assumed to be logarithms.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point() + scale_x_log10() + annotation_logticks(sides = "b")
```
"""
function annotation_logticks(; base=10, sides="bl", short=0.01, mid=0.02, long=0.03, color="black", colour=color, linewidth=1,
    linetype="solid", alpha=1)
    all(in("trbl"), sides) || throw(ArgumentError("sides should only contain the letters t, r, b and l, not \"$sides\""))
    look = Dict{Symbol,Any}(:color => (Makie.to_color(colour), alpha), :linewidth => linewidth, :linestyle => to_linestyle(linetype))
    return annotation_layer("annotation_logticks", function (panel)
        panel.polar && throw(ArgumentError("annotation_logticks can't be used with coord_polar."))
        specs = LayerSpec[]
        turned = Dict('b' => 'l', 'l' => 'b', 't' => 'r', 'r' => 't')
        for side in unique(sides)
            panel.flip && (side = turned[side])
            is_x = side in "bt"
            (lo, hi), scale = is_x ? (panel.x, panel.xscale) : (panel.y, panel.yscale)
            logarithmic = scale !== identity
            low, high = logarithmic ? log.(base, (max(lo, floatmin()), hi)) : (lo, hi)
            for (len, multiples) in ((long, [1]), (mid, base == 10 ? [5] : Int[]), (short, [m for m in 2:base-1 if !(base == 10 && m == 5)]))
                at = [m * float(base)^k for k in floor(Int, low)-1:ceil(Int, high) for m in multiples]
                logarithmic || (at = round.(log.(base, at); digits=12))
                filter!(v -> lo <= v <= hi, at)
                isempty(at) && continue
                from, to = side in "bl" ? (0, len) : (1 - len, 1)
                names = is_x ? (:ymin, :ymax) : (:xmin, :xmax)
                push!(specs, LayerSpec(is_x ? :VLines : :HLines, Any[at], merge(look, Dict{Symbol,Any}(names[1] => from, names[2] => to))))
            end
        end
        specs
    end)
end
annotation_logticks(plot::GGPlot; kwargs...) = plot + annotation_logticks(; kwargs...)

"""
Internal function. The polygons of a map: a table with the columns `long` (or `lon`, `x`), `lat` (or `y`) and `group`, or anything
that has geometries with GeoInterface.jl.
"""
function map_polygons(map_)
    if is_table(map_)
        df = to_dataframe(map_)
        column(names_...) = (i = findfirst(n -> hasproperty(df, n), names_); isnothing(i) ? nothing : names_[i])
        x, y = column(:long, :lon, :x), column(:lat, :y)
        if !isnothing(x) && !isnothing(y)
            group = column(:group, :region, :id)
            parts = isnothing(group) ? [df] : collect(groupby(df, group; sort=false))
            return [Makie.Polygon(Point2d.(p[!, x], p[!, y])) for p in parts if nrow(p) > 2]
        end
        geometries = df[!, geometry_column(df)]
    elseif GeoInterface.isfeaturecollection(map_)
        geometries = [GeoInterface.geometry(f) for f in GeoInterface.getfeature(map_)]
    else
        geometries = map_ isa AbstractVector ? map_ : [map_]
    end
    return reduce(vcat, [GeometryParts(g).polygons for g in geometries if !_no_geometry(g)]; init=Makie.Polygon{2,Float64}[])
end

"""
    annotation_map(map; fill = "grey20", color = nothing, ...)
    annotation_map(plot::GGPlot, map; ...)

Draw a map that is the same in all facets, and has no effect on the axes. `map` is a table with the columns `long`, `lat` and
`group`, or geometries that support GeoInterface.jl, such as the ones of NaturalEarth.jl.

# Examples

```julia
square = DataFrame(long = [0, 4, 4, 0], lat = [0, 0, 3, 3], group = 1);
cities = DataFrame(long = [1, 3], lat = [1, 2]);

ggplot(cities, @aes(long, lat)) + annotation_map(square, fill = "lightgrey") + geom_point()
```
"""
function annotation_map(map_; fill="grey20", color=nothing, colour=color, linewidth=0.5, alpha=1)
    shapes = map_polygons(map_)
    look = Dict{Symbol,Any}(:color => (Makie.to_color(fill), alpha), :strokecolor => something(colour, :transparent),
        :strokewidth => isnothing(colour) ? 0 : linewidth)
    return annotation_layer("annotation_map", _ -> [LayerSpec(:Poly, Any[shapes], copy(look))])
end
annotation_map(plot::GGPlot, map_; kwargs...) = plot + annotation_map(map_; kwargs...)

"""
    annotation_borders(map; fill = nothing, color = "grey50", xlim, ylim, ...)
    annotation_borders(plot::GGPlot, map; ...)

Add the borders of a map as a layer. `map` is the same as in [`annotation_map`](@ref). Unlike there, the axes show all of the
map, or the shapes that are at least partly between `xlim` and `ylim`.

# Examples

```julia
square = DataFrame(long = [0, 4, 4, 0], lat = [0, 0, 3, 3], group = 1);
cities = DataFrame(long = [1, 3], lat = [1, 2]);

ggplot(cities, @aes(long, lat)) + annotation_borders(square) + geom_point()
```
"""
function annotation_borders(map_; fill=nothing, color="grey50", colour=color, xlim=nothing, ylim=nothing, kwargs...)
    inside(v, limits) = isnothing(limits) || (minimum(v) <= maximum(limits) && maximum(v) >= minimum(limits))
    shapes = filter(s -> inside(first.(s.exterior), xlim) && inside(last.(s.exterior), ylim), map_polygons(map_))
    isempty(shapes) && throw(ArgumentError("There are no borders between these limits."))
    data = reduce(vcat, [DataFrame(x=first.(s.exterior), y=last.(s.exterior), group=i) for (i, s) in enumerate(shapes)])
    return geom_polygon(data, aes(x=:x, y=:y, group=:group); inherit_aes=false, show_legend=false, fill=something(fill, RGBA(0, 0, 0, 0)),
        color=colour, kwargs...)
end
annotation_borders(plot::GGPlot, map_; kwargs...) = plot + annotation_borders(map_; kwargs...)

# issue 215
@testitem "annotations" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    drawn(p) = axis(p).plots
    df = DataFrame(x=[0.0, 10], y=[0.0, 100], g=["a", "b"])
    p = ggplot(df, @aes(x, y, color = g)) + geom_point()

    text = drawn(p + annotate("text", x=[2, 4], y=50, label=["a", "b"], color="red"))[end]
    @test text.type == :Text && text.args[1] == [2, 4] && text.args[2] == [50, 50] && text.kwargs[:text] == ["a", "b"]
    @test TidierPlots.as_GridLayout(ggplot(df, @aes(x, y)) + geom_point() + annotate("point", x=1, y=1, color=["red"])) isa Any
    @test_throws ArgumentError annotate("text", x=1:2, y=1:3, label="a")
    @test_throws ArgumentError annotate("text", label="a")

    # infinite positions are the edges
    q = axis(p + annotate("rect", xmin=3, xmax=4, ymin=-Inf, ymax=Inf, alpha=0.2))
    @test q.kwargs[:limits] == ((-0.5, 10.5), (-5, 105))
    @test extrema(last.(q.plots[end].args[1])) == (-5, 105)
    corner = axis(p + annotate("text", x=Inf, y=-Inf, label="a", hjust=1) + coord_cartesian(xlim=(0, 5)))
    @test corner.plots[end].args[1] == [5] && corner.plots[end].args[2] == [-5]
    bars = axis(ggplot(df, @aes(g, y)) + geom_col() + annotate("text", x=Inf, y=1, label="a"))
    @test bars.kwargs[:limits][1][1] < 0.6 && bars.kwargs[:limits][1][2] > 2.4
    @test axis(ggplot(df[2:2, :], @aes(x, y)) + geom_point() + annotate("rect", xmin=1, xmax=1000, ymin=-Inf, ymax=Inf) + scale_x_log10()).kwargs[:limits][1][1] > 0
    @test !haskey(axis(p).kwargs, :limits)

    # insets
    inset = ggplot(df, @aes(x = g)) + geom_bar()
    place = TidierPlots.inset_layout(TidierPlots.Inset(TidierPlots.as_GridLayout(inset), (5, 10), (-Inf, 50)), ((0, 10), (0, 100)),
        (identity, identity), Dict(), TidierPlots.CoordOptions())
    @test place.halign == 1 && place.valign == 0 && place.colsizes == [Makie.Relative(0.5)]
    reversed = TidierPlots.inset_layout(TidierPlots.Inset(TidierPlots.as_GridLayout(inset), (5, 10), (-Inf, Inf)), ((0, 10), (0, 100)),
        (identity, identity), Dict(:xreversed => true), TidierPlots.CoordOptions())
    @test reversed.halign == 0

    square = DataFrame(long=[0, 4, 4, 0, 5, 6, 6], lat=[0, 0, 3, 3, 5, 5, 6], group=[1, 1, 1, 1, 2, 2, 2])
    wide = ggplot(DataFrame(x=[1, 100, 10000], y=[2.0, 3, 4]), @aes(x, y)) + geom_point()
    ticks = drawn(wide + scale_x_log10() + annotation_logticks(sides="b"))
    @test ticks[2].type == :VLines && ticks[2].args[1] == [1, 10, 100, 1000, 10000]
    @test 50 in ticks[3].args[1] && 20 in ticks[4].args[1]
    @test drawn(wide + annotation_logticks(sides="l"))[2].args[1] ≈ [2, 3, 4]
    image = drawn(annotation_raster(p, ["red" "blue"; "green" "black"], xmin=2, xmax=4))[end]
    @test image.args[1] == (2, 4) && image.args[2] == (-5, 105) && image.args[3][1, 2] == Makie.to_color("red")

    for layer in (annotate("segment", x=1, xend=5, y=1, yend=50, arrow=arrow()), annotate("curve", x=1, xend=5, y=1, yend=50),
        annotate("label", x=5, y=50, label="hi"), annotate("pointrange", x=5, y=50, ymin=40, ymax=60, color="red"),
        annotation_custom(inset, xmin=5, xmax=9, ymin=10, ymax=60), annotation_raster(["red" "blue"], interpolate=true),
        annotation_map(square), annotation_borders(square, xlim=(0, 3)), annotate("rect", xmin=-Inf, xmax=4, ymin=20, ymax=Inf))
        @test plot_will_render(p + layer)
        @test plot_will_render(p + layer + facet_wrap(:g))
        @test plot_will_render(p + layer + coord_flip())
    end
    free = p + annotate("rect", xmin=-Inf, xmax=Inf, ymin=20, ymax=30, alpha=0.2) + facet_wrap(:g, scales="free")
    @test plot_will_render(free)
    @test_throws ArgumentError annotation_custom(1)
    @test_throws "coord_polar" draw_ggplot(p + annotation_logticks() + coord_polar())
end
