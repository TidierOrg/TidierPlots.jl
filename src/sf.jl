# coordinate reference systems, and other layers for geometries

# the method for this is in the extension for Proj.jl
function crs_transformation end
can_transform() = !isempty(methods(crs_transformation, Tuple{String,String}))

# a reference system as text that Proj.jl understands
crs_text(::Nothing) = nothing
crs_text(crs::Integer) = "EPSG:$crs"
crs_text(crs::Union{AbstractString,Symbol}) = String(string(crs))
function crs_text(crs)
    hasproperty(crs, :val) || throw(ArgumentError("The crs should be a number of the EPSG, such as 3857, or text, such as \"+proj=moll\", not a $(typeof(crs))"))
    val = crs.val
    return val isa Tuple ? crs_text(first(val)) : crs_text(val)
end

is_geographic_text(crs) = is_geographic((; val=crs))

function transformation_between(from, to)
    (isnothing(from) || isnothing(to) || from == to) && return identity
    if !can_transform()
        # these differ by a few meters at most
        is_geographic_text(from) && is_geographic_text(to) && return identity
        throw(ArgumentError("Changing the coordinate reference system from $(first(from, 60)) to $(first(to, 60)) needs the package Proj.jl. Run `using Proj` first."))
    end
    return crs_transformation(from, to)
end

function transform_parts(p::GeometryParts, f)
    f === identity && return p
    seen(points) = filter(q -> all(isfinite, q), f.(points))
    polygons = Makie.Polygon{2,Float64}[]
    for q in p.polygons
        outside = Point2d.(seen(q.exterior))
        length(outside) > 2 || continue
        push!(polygons, Makie.Polygon(outside, Vector{Point2d}[r for r in (Point2d.(seen(r)) for r in q.interiors) if length(r) > 2]))
    end
    return GeometryParts(polygons, [l for l in (Point2d.(seen(l)) for l in p.lines) if length(l) > 1], Point2d.(seen(p.points)))
end

"""
    coord_sf(; crs = nothing, default_crs = nothing, xlim = nothing, ylim = nothing, expand = true, datum = 4326)
    coord_sf(plot::GGPlot; ...)

Draw all layers of geometries in the same coordinate reference system, with lines of longitude and latitude. The systems of the data are known if the package that read it supports this,
such as GeoJSON.jl and ArchGDAL.jl.

Changing between systems needs the package Proj.jl: run `using Proj` first.

# Arguments

- `crs`: the coordinate reference system of the map: a number of the EPSG such as `3857`, text for Proj such as "+proj=moll", or an object of GeoFormatTypes.jl. The default is the one of the first
  layer
- `default_crs`: the system of layers that are not geometries, such as [`geom_point`](@ref), and of the limits. The default is the one of the map. Use `4326` for longitude and latitude in degrees
- `xlim`, `ylim`: limits, which are exact
- `expand`: whether there is space between the data and the edges of the map
- `datum`: the system of the grid lines. `nothing` uses the coordinates of the map instead

# Examples

```julia
using Proj, NaturalEarth, DataFrames

world = DataFrame(naturalearth("admin_0_countries", 110));
p = ggplot(world) + geom_sf(fill = "white")
p + coord_sf(crs = "+proj=robin")

cities = DataFrame(long = [4.9, 13.4], lat = [52.4, 52.5]);
p + geom_point(@aes(long, lat), data = cities, color = "red") +
    coord_sf(crs = 3035, default_crs = 4326, xlim = (-10, 30), ylim = (35, 70))
```
"""
function coord_sf(; crs=nothing, default_crs=nothing, xlim=nothing, ylim=nothing, expand=true, datum=4326)
    return _coord(; kind=:sf, crs=crs_text(crs), default_crs=crs_text(default_crs), datum=crs_text(datum), xlim=_limit(xlim), ylim=_limit(ylim), expand=expand_sides(expand))
end
coord_sf(plot::GGPlot; kwargs...) = plot + coord_sf(; kwargs...)

with_options(coord::CoordOptions; changes...) = CoordOptions(; (n => getfield(coord, n) for n in fieldnames(CoordOptions))..., changes...)

# a layer after `place` moved it, as a layer again
function place_layer(l::LayerSpec, place, ranges)
    return map(bend_layer(l, place, ranges)) do s
        args = s.type in (:Lines, :Scatter, :Text, :TextLabel, :LineSegments) && length(s.args) == 1 ? Any[Float64.(first.(s.args[1])), Float64.(last.(s.args[1]))] : Any[s.args...]
        LayerSpec(s.type, args, Dict{Symbol,Any}(s.kwargs))
    end
end

"""
Internal function. Moves all layers to the coordinate reference system `crs` of the map, and finds its limits. `placed` has the layers of geometries, which
are there already. Returns the coordinates to draw with: ordinary ones, unless the map has a projection.
"""
function prepare_sf!(layers, placed, coord::CoordOptions, crs)
    between = transformation_between(coord.default_crs, crs)
    if between !== identity
        others = [spec_ranges(l) for panel in values(layers) for l in panel if !haskey(placed, l)]
        own = Tuple(shown_range(Float64[v for r in others for v in r[i]], (coord.xlim, coord.ylim), i) for i in 1:2)
        for (p, panel) in layers
            layers[p] = reduce(vcat, [haskey(placed, l) ? [l] : place_layer(l, between, own) for l in panel]; init=LayerSpec[])
        end
        if !isnothing(coord.xlim) || !isnothing(coord.ylim)
            all(l -> !isnothing(l) && all(!isnothing, l), (coord.xlim, coord.ylim)) || throw(ArgumentError("With a default_crs, coord_sf needs both ends of both xlim and ylim."))
            points = filter(p -> all(isfinite, p), [between(Point2d(x, y)) for x in range(coord.xlim...; length=50) for y in range(coord.ylim...; length=50)])
            isempty(points) && throw(ArgumentError("The limits are outside of the map."))
            coord = with_options(coord; xlim=extrema(first, points), ylim=extrema(last, points))
        end
    end
    found = [spec_ranges(l) for panel in values(layers) for l in panel]
    ranges = Any[Float64[v for r in found for v in r[i] if isfinite(v)] for i in 1:2]
    geographic = !isnothing(crs) && is_geographic_text(crs)
    projected = !isnothing(crs) && !geographic && !isnothing(coord.datum) && can_transform()
    coord = with_options(coord; kind=projected ? :sf : :cartesian, ratio=geographic ? :map : 1, crs)
    return coord, ranges, geographic
end

# labels such as 10°W
function degrees_label(v, axis)
    axis = string(axis) in ("x", "xticks") ? ("W", "", "E") : ("S", "", "N")
    return string(plain_degrees(abs(v), axis), "°", axis[Int(sign(v))+2])
end
degree_labels(axis) = values -> [degrees_label(round(v; digits=8), axis) for v in values]

"""
Internal function. The axis of a map with a projection, for layers that are in its units.
"""
function sf_axis(layers, coord::CoordOptions, ranges, opt, look)
    box = map(1:2) do i
        limit = get(opt, :limits, nothing)
        lo, hi = isempty(ranges[i]) ? (0.0, 1.0) : extrema(ranges[i])
        lo == hi && ((lo, hi) = (lo - 0.5, hi + 0.5))
        low, high = get(opt, i == 1 ? :xautolimitmargin : :yautolimitmargin, (0.05, 0.05))
        a, b = limit isa Tuple && limit[i] isa Tuple ? limit[i] : (nothing, nothing)
        (something(a, lo - low * (hi - lo)), something(b, hi + high * (hi - lo)))
    end
    to, back = transformation_between(coord.datum, coord.crs), transformation_between(coord.crs, coord.datum)
    # what longitudes and latitudes can be seen. Going back and forth finds places that are not on the globe
    size_ = maximum(b -> b[2] - b[1], box)
    seen = Point2d[]
    for x in range(box[1]...; length=50), y in range(box[2]...; length=50)
        q = back(Point2d(x, y))
        all(isfinite, q) && abs(q[2]) <= 90 && hypot((to(q) - Point2d(x, y))...) < 0.01 * size_ && push!(seen, q)
    end
    shown = isempty(seen) ? ((-180.0, 180.0), (-90.0, 90.0)) : (extrema(first, seen), extrema(last, seen))
    place(p) = (q = abs(p[2]) > 90.0001 ? Point2d(NaN) : to(p); Point2f(q))
    jumps(p, q) = (a = place(p); b = place(q); all(isfinite, a) && all(isfinite, b) && hypot((a - b)...) > 0.3 * size_)
    return map_axis([], place, jumps, shown, opt, look; format=degrees_label, box=Tuple(box), content=Makie.PlotSpec[_makie(l) for l in layers])
end

# ---- points of geometries ----------------------------------------------------------------

ring_area(r) = sum(p[1] * q[2] - q[1] * p[2] for (p, q) in zip(r, [r[2:end]; r[1:1]])) / 2

# the middle of the widest part of a polygon at half of its height
function point_inside(p::Makie.Polygon)
    rings = [p.exterior, p.interiors...]
    lo, hi = extrema(last, p.exterior)
    best = (-1.0, first(p.exterior))
    # not exactly in the middle, where there may be corners
    for share in (0.5001, 0.4, 0.6)
        y = lo + share * (hi - lo)
        xs = sort!([a[1] + (y - a[2]) / (b[2] - a[2]) * (b[1] - a[1]) for r in rings for (a, b) in zip(r, [r[2:end]; r[1:1]]) if (a[2] > y) != (b[2] > y)])
        for i in 1:2:length(xs)-1
            xs[i+1] - xs[i] > best[1] && (best = (xs[i+1] - xs[i], Point2d((xs[i] + xs[i+1]) / 2, y)))
        end
        best[1] > 0 && break
    end
    return best[2]
end

function ring_center(r)
    a = ring_area(r)
    abs(a) < 1e-300 && return sum(r) / length(r)
    # relative to a corner, which is more exact for small shapes far from zero
    o, s = r[1], Point2d(0)
    for (p, q) in zip(r, [r[2:end]; r[1:1]])
        p, q = p - o, q - o
        s += (p + q) * (p[1] * q[2] - q[1] * p[2])
    end
    return o + s / 6a
end

function line_middle(l)
    lengths = cumsum([hypot((q - p)...) for (p, q) in zip(l, l[2:end])])
    half = lengths[end] / 2
    i = searchsortedfirst(lengths, half)
    before = i == 1 ? 0.0 : lengths[i-1]
    lengths[i] == before && return l[i]
    return l[i] + (l[i+1] - l[i]) * ((half - before) / (lengths[i] - before))
end

function geometry_point(p::GeometryParts, of)
    of isa Function && return Point2d(of(p))
    if !isempty(p.polygons)
        of == "surface" && return point_inside(argmax(q -> abs(ring_area(q.exterior)), p.polygons))
        rings = [(r, i == 1 ? 1 : -1) for q in p.polygons for (i, r) in enumerate([q.exterior, q.interiors...])]
        total = sum(s * abs(ring_area(r)) for (r, s) in rings)
        return sum(s * abs(ring_area(r)) * ring_center(r) for (r, s) in rings) / total
    end
    isempty(p.lines) || return line_middle(argmax(l -> sum(hypot((b - a)...) for (a, b) in zip(l, l[2:end])), p.lines))
    isempty(p.points) && return Point2d(NaN)
    return of == "surface" ? p.points[1] : sum(p.points) / length(p.points)
end

# a layer that is drawn at a point of each geometry
function at_geometries(geom::Geom)
    function find_points(aes_dict, args_dict, required_aes, plot_data)
        of = string(pop!(args_dict, "point", "surface"))
        of in ("surface", "centroid") || throw(ArgumentError("point should be \"surface\" or \"centroid\", not \"$of\""))
        aes_dict, args_dict, _, plot_data = handle_sf(aes_dict, args_dict, required_aes, plot_data)
        delete!(args_dict, "legend_geom")
        delete!(aes_dict, :geometry)
        points = [geometry_point(p, of) for p in plot_data.__geometry]
        plot_data = select(plot_data, Not(:__geometry))
        plot_data.__x, plot_data.__y = first.(points), last.(points)
        plot_data = plot_data[isfinite.(plot_data.__x), :]
        aes_dict[:x], aes_dict[:y] = :__x => identity, :__y => identity
        return geom.pre_function(aes_dict, args_dict, copy(geom.required_aes), plot_data)
    end
    return Geom(geom.aes, geom.args, geom.required_aes, geom.special_aes, geom.data, geom.visual, geom.axis_options,
        find_points, geom.post_function, geom.grouping_aes)
end
at_geometries(geoms::AbstractVector) = at_geometries.(geoms)

"""
    stat_sf_coordinates(aes(...); geom = "point", point = "surface", ...)
    geom_sf_text(aes(label = ...); point = "surface", ...)
    geom_sf_label(aes(label = ...); point = "surface", ...)

Draw something at one point of each geometry of a map: points or another geom, text, or text with a background. The point of a polygon is inside of it with "surface", also if it has a strange shape or holes. With "centroid", it is
the center of mass, which can be outside.

# Required Aesthetics

- `geometry`: does not have to be given if the data has a column of geometries
- `label` for text

All other aesthetics and arguments are the ones of [`geom_text`](@ref), [`geom_label`](@ref) or the `geom`.

# Examples

```julia
import GeoInterface as GI

df = DataFrame(
    name = ["a", "b"],
    geometry = [
        GI.Polygon([[(0, 0), (2, 0), (2, 2), (0, 2), (0, 0)]]),
        GI.Polygon([[(2, 0), (4, 0), (3, 2), (2, 0)]])
    ])

ggplot(df) + geom_sf() + geom_sf_text(@aes(label = name))
```
"""
stat_sf_coordinates(args...; geom="point", kwargs...) = at_geometries(geom_by_name(geom)(args...; kwargs...))
stat_sf_coordinates(plot::GGPlot, args...; kwargs...) = plot + stat_sf_coordinates(args...; kwargs...)
geom_sf_text(args...; kwargs...) = stat_sf_coordinates(args...; geom="text", kwargs...)
geom_sf_label(args...; kwargs...) = stat_sf_coordinates(args...; geom="label", kwargs...)

@doc (@doc stat_sf_coordinates) geom_sf_text
@doc (@doc stat_sf_coordinates) geom_sf_label

# issue 223
@testitem "points of geometries, and coord_sf" setup=[TidierPlotsSetup, MapSetup] begin
    inside(coords; of="surface") = TidierPlots.geometry_point(TidierPlots.GeometryParts(coords), of)
    @test inside(GI.Polygon([square(10, 50, 2)]))[1] ≈ 11
    @test inside(GI.Polygon([square(10, 50, 2)]); of="centroid") ≈ [11, 51]
    # a U, whose center is not in it
    u = GI.Polygon([[(0, 0), (3, 0), (3, 3), (2, 3), (2, 1), (1, 1), (1, 3), (0, 3), (0, 0)]])
    at = inside(u)
    @test 0 < at[1] < 1 || 2 < at[1] < 3
    @test inside(u; of="centroid") ≈ [1.5, (4 * 1.5 - 1 * 0 + 3 * 0.5 - 4 * 1.5 + 2 * 2 * 2) / 7] atol = 0.5
    # a hole in the middle
    at = inside(GI.Polygon([square(0, 0, 3), square(1, 1)]))
    @test !(1 < at[1] < 2)
    @test inside(GI.LineString([(0, 0), (1, 0), (4, 0)])) ≈ [2, 0]
    @test inside(GI.Point(3, 4)) ≈ [3, 4]

    p = ggplot(squares) + geom_sf()
    text = drawn(p + geom_sf_text(@aes(label = name)))[2]
    @test text.type == :Text && length(text.args[1]) == 3
    @test drawn(p + geom_sf_label(@aes(label = name)))[2].type == :TextLabel
    @test drawn(p + stat_sf_coordinates(size=20, point="centroid"))[2].args[1][3] ≈ 4.5
    @test plot_will_render(p + geom_sf_text(@aes(label = name, color = name), size=20) + facet_wrap(:name))
    @test_throws ArgumentError drawn(p + stat_sf_coordinates(point="nope"))

    # without projections
    q = p + coord_sf(xlim=(0, 3), ylim=(50, 52))
    @test axis_of(q).kwargs[:limits] == ((0, 3), (50, 52))
    @test axis_of(q).kwargs[:aspect] == DataAspect()
    @test plot_will_render(q + geom_point(aes(x=:v, y=:v)))
    degrees = axis_of(p + coord_sf(crs=4326))
    @test degrees.kwargs[:aspect] isa AxisAspect
    @test degrees.kwargs[:xtickformat]([-10, 0, 2.5]) == ["10°W", "0°", "2.5°E"]
    @test axis_of(p + coord_sf(crs=4326, expand=false)).kwargs[:xautolimitmargin] == (0, 0)
    @test TidierPlots.crs_text((; val=(3857,))) == "EPSG:3857" && TidierPlots.crs_text("+proj=moll") == "+proj=moll"
    @test_throws ArgumentError coord_sf(crs=1.5)
    if !TidierPlots.can_transform()
        @test_throws "using Proj" drawn(p + coord_sf(crs=3857, default_crs=4326) + geom_point(aes(x=:v, y=:v)))
    end
end
