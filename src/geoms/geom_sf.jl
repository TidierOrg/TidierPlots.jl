# the parts of one geometry
struct GeometryParts
    polygons::Vector{Makie.Polygon{2,Float64}}
    lines::Vector{Vector{Point2d}}
    points::Vector{Point2d}
end

GeometryParts(geom) = add_parts!(GeometryParts([], [], []), GeoInterface.trait(geom), geom)

_point2(p) = Point2d(GeoInterface.x(p), GeoInterface.y(p))
_points2(geom) = Point2d[_point2(p) for p in GeoInterface.getpoint(geom)]

function add_parts!(parts::GeometryParts, ::GeoInterface.AbstractPointTrait, geom)
    GeoInterface.isempty(geom) || push!(parts.points, _point2(geom))
    return parts
end

function add_parts!(parts::GeometryParts, ::GeoInterface.AbstractCurveTrait, geom)
    line = _points2(geom)
    isempty(line) || push!(parts.lines, line)
    return parts
end

function add_parts!(parts::GeometryParts, ::GeoInterface.AbstractPolygonTrait, geom)
    # less than three points have no area
    rings = [r for r in (_points2(ring) for ring in GeoInterface.getgeom(geom)) if length(unique(r)) >= 3]
    isempty(rings) || push!(parts.polygons, Makie.Polygon(rings[1], rings[2:end]))
    return parts
end

function add_parts!(parts::GeometryParts, ::Union{GeoInterface.AbstractGeometryCollectionTrait,
        GeoInterface.AbstractPolyhedralSurfaceTrait}, geom)
    for g in GeoInterface.getgeom(geom)
        add_parts!(parts, GeoInterface.trait(g), g)
    end
    return parts
end

function add_parts!(parts::GeometryParts, ::GeoInterface.AbstractFeatureTrait, feature)
    geom = GeoInterface.geometry(feature)
    return isnothing(geom) ? parts : add_parts!(parts, GeoInterface.trait(geom), geom)
end

add_parts!(::GeometryParts, ::Any, geom) =
    throw(ArgumentError("geom_sf can't draw a $(typeof(geom)). The geometry column should contain geometries that support GeoInterface.jl"))

corners(p::GeometryParts) = Iterators.flatten((p.points, p.lines..., (q.exterior for q in p.polygons)...))

_no_geometry(g) = ismissing(g) || isnothing(g)

function geometry_column(df::DataFrame)
    is_geometry(col) = any(g -> !_no_geometry(g) && GeoInterface.isgeometry(g),
        Iterators.take(Iterators.filter(!_no_geometry, df[!, col]), 1))
    for col in unique(vcat(intersect([:geometry, :geom], propertynames(df)), propertynames(df)))
        is_geometry(col) && return col
    end
    throw(ArgumentError("geom_sf did not find a column of geometries in the data. Use aes(geometry = ...) to choose one."))
end

# common codes of coordinate reference systems in longitude and latitude
const _geographic_epsg = (4326, 4979, 4269, 4267, 4258, 4937, 4230, 4277, 4283, 7844, 4167, 4171, 4490, 4612,
    6668, 4617, 4674, 4148)

function is_geographic(crs)
    (isnothing(crs) || !hasproperty(crs, :val)) && return false
    text = strip(string(crs.val))
    occursin(r"^(GEOGCS|GEOGCRS|GEODCRS)"i, text) && return true
    occursin(r"\+proj=(longlat|latlong)", text) && return true
    code = match(r"^\D*(\d+)\D*$", text)
    return !isnothing(code) && tryparse(Int, code[1]) in _geographic_epsg
end

function handle_sf(aes_dict, args_dict, required_aes, plot_data)
    # these can be inherited from the plot, and are not used
    for k in vcat(_x_positions, _y_positions)
        delete!(aes_dict, k)
    end
    source, f = get(() -> geometry_column(plot_data) => identity, aes_dict, :geometry)
    geometries = select(plot_data, source => f => :geometry).geometry

    keep = findall(!_no_geometry, geometries)
    plot_data = plot_data[keep, :]
    geometries = geometries[keep]
    parts = GeometryParts[GeometryParts(g) for g in geometries]
    target = pop!(args_dict, "sf_crs", nothing) # a Ref with the system of the map, for coord_sf
    plot_data[!, :__geometry] = parts
    aes_dict[:geometry] = :__geometry => identity

    if !isempty(geometries)
        crs = GeoInterface.crs(parent(plot_data))
        isnothing(crs) && (crs = GeoInterface.crs(first(geometries)))
        args_dict["geographic"] = is_geographic(crs)
        if !isnothing(target)
            isnothing(target[]) && (target[] = crs_text(crs))
            f = transformation_between(crs_text(crs), target[])
            plot_data[!, :__geometry] = parts = transform_parts.(parts, Ref(f))
        end
    end

    # what the keys in the legend look like
    if all(p -> isempty(p.polygons), parts)
        args_dict["legend_geom"] = all(p -> isempty(p.lines), parts) ? "geom_point" : "geom_path"
    end
    return aes_dict, args_dict, required_aes, plot_data
end

"""
Internal function. Turns a layer of geometries into layers of polygons, lines, and points. `has_fill` is
false if the fill was not given, and `:color` is only a default.
"""
function geometry_layers(parts::AbstractVector, kwargs::Dict, has_fill::Bool)
    n = length(parts)
    at(k, i, default=nothing) = (v = get(kwargs, k, default); v isa AbstractVector && length(v) == n ? v[i] : v)
    # the color of row i, with the alpha that is either mapped or an option
    function with_alpha(color, i)
        c = Makie.to_color(color)
        fill = at(:color, i)
        a = (fill isa Tuple ? fill[2] : 1) * at(:alpha, i, 1)
        return RGBAf(Makie.Colors.color(c), Makie.Colors.alpha(c) * a)
    end
    fill_color(i, default) = has_fill ? with_alpha(first(at(:color, i)), i) : with_alpha(default, i)
    has_outline = haskey(kwargs, :strokecolor)
    outline(i, default) = Makie.to_color(at(:strokecolor, i, default))

    handled = (:color, :strokecolor, :alpha, :linewidth, :strokewidth, :linestyle, :marker, :markersize)
    others(visual) = Dict{Symbol,Any}(p for p in kwargs if !(p.first in handled) && p.first in accepted_options_by_type(visual))
    layers = LayerSpec[]

    # one plot can only have one width and style of outline
    style(i, default) = (at(:linewidth, i, at(:strokewidth, i, default)), at(:linestyle, i))
    for (kind, default) in ((:polygons, 0.5), (:lines, 1.5))
        rows = [i for i in 1:n if !isempty(getfield(parts[i], kind))]
        styles = [style(i, default) for i in rows]
        for s in unique(styles)
            these = rows[[isequal(s, t) for t in styles]]
            if kind == :polygons
                k = others(:Poly)
                each(f) = reduce(vcat, [fill(f(i), length(parts[i].polygons)) for i in these])
                k[:color] = each(i -> fill_color(i, RGB(0.9, 0.9, 0.9)))
                k[:strokecolor] = each(i -> outline(i, RGB(0.35, 0.35, 0.35)))
                k[:strokewidth], k[:linestyle] = s
                push!(layers, LayerSpec(:Poly, Any[reduce(vcat, [parts[i].polygons for i in these])], k))
            else
                x, y, colors = Float64[], Float64[], RGBAf[]
                for i in these, line in parts[i].lines
                    # a gap between the lines
                    append!(x, first.(line), NaN)
                    append!(y, last.(line), NaN)
                    append!(colors, fill(with_alpha(outline(i, RGB(0, 0, 0)), i), length(line) + 1))
                end
                k = others(:Lines)
                k[:color] = allequal(colors) ? first(colors) : colors
                k[:linewidth], k[:linestyle] = s
                push!(layers, LayerSpec(:Lines, Any[x, y], k))
            end
        end
    end

    rows = [i for i in 1:n for _ in parts[i].points]
    if !isempty(rows)
        points = reduce(vcat, [p.points for p in parts])
        k = others(:Scatter)
        k[:color] = [has_fill ? fill_color(i, RGB(0, 0, 0)) : with_alpha(outline(i, RGB(0, 0, 0)), i) for i in rows]
        if has_fill && has_outline
            k[:strokecolor] = [outline(i, RGB(0, 0, 0)) for i in rows]
            k[:strokewidth] = at(:strokewidth, 1, 1)
        end
        for a in (:marker, :markersize)
            haskey(kwargs, a) || continue
            values = [at(a, i) for i in rows]
            k[a] = allequal(values) ? first(values) : values
        end
        push!(layers, LayerSpec(:Scatter, Any[first.(points), last.(points)], k))
    end
    return layers
end

"""
    geom_sf(aes(...), ...)
    geom_sf(plot::GGPlot, aes(...), ...)

Draws maps from a column of geometries: points, lines, polygons (with or without holes), the
multi-part versions of these, and collections of them.

Any geometry that supports [GeoInterface.jl](https://github.com/JuliaGeo/GeoInterface.jl) can be used,
such as the ones that are read by GeoJSON.jl, Shapefile.jl, NaturalEarth.jl, ArchGDAL.jl and
GeoDataFrames.jl.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column

# Required Aesthetics

- `geometry`: does not have to be given if the data has a column of geometries. A column named
  `geometry` or `geom` is used first

# Optional Aesthetics (see [`aes`](@ref))

- `fill`: the inside of polygons and points
- `color` / `colour`: lines, points, and the outline of polygons
- `alpha`: does not change the outline of polygons
- `linewidth`, `linetype`: lines, and the outline of polygons
- `size`, `shape`: points

# Optional Arguments

- the same names as the optional aesthetics, for values that are the same everywhere

# Details

One unit is as long on the x axis as it is on the y axis. If the coordinate reference system of the
data is known to be longitude and latitude, the ratio is corrected for the latitude in the middle
of the map. Use [`coord_fixed`](@ref) to set another ratio, and [`coord_cartesian`](@ref) to zoom in.

Coordinates are drawn as they are. If layers have different coordinate reference systems, or to use another one, add [`coord_sf`](@ref).

In each layer, polygons are drawn first, then lines, then points.

# Examples

```julia
using TidierPlots, DataFrames
import GeoInterface as GI

df = DataFrame(
    name = ["a", "b"],
    geometry = [
        GI.Polygon([[(0, 0), (2, 0), (2, 2), (0, 2), (0, 0)]]),
        GI.Polygon([[(2, 0), (4, 0), (3, 2), (2, 0)]])
    ])

ggplot(df) + geom_sf(@aes(fill = name))
```
"""
geom_sf = geom_template("geom_sf", ["geometry"], :Geometry;
    pre_function=handle_sf,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))

@testsnippet MapSetup begin
    import GeoInterface as GI
    first_axis(x) = x isa Makie.BlockSpec ? x : first_axis(x.content[1][2])
    axis_of(p) = first_axis(TidierPlots.as_GridLayout(p))
    drawn(p) = axis_of(p).plots
    square(x, y, w=1) = [(x, y), (x + w, y), (x + w, y + w), (x, y + w), (x, y)]
    # a square with a hole, two squares, and a square
    squares = DataFrame(name=["a", "b", "c"], v=[1.0, 5, 9], geometry=[
        GI.Polygon([square(0, 50, 3), square(1, 51)]),
        GI.MultiPolygon([[square(3, 50)], [square(3, 52)]]),
        GI.Polygon([square(4, 51)])])
end

@testitem "geom_sf polygons" setup = [TidierPlotsSetup, MapSetup] begin
    p = ggplot(squares) + geom_sf(@aes(fill = name))
    shapes = only(drawn(p))
    @test shapes.type == :Poly
    @test [length(s.interiors) for s in shapes.args[1]] == [1, 0, 0, 0]
    # both parts of the second row have its color
    @test shapes.kwargs[:color][2] == shapes.kwargs[:color][3]
    @test length(unique(shapes.kwargs[:color])) == 3
    @test axis_of(p).kwargs[:aspect] == DataAspect()
    @test plot_will_render(p)

    @test plot_images_equal(p, geom_sf(ggplot(squares), @aes(fill = name)))
    @test plot_images_equal(p, ggplot(squares) + geom_sf(@aes(geometry, fill = name)))
    # x and y belong to other layers
    @test plot_images_equal(p, ggplot(squares, @aes(x = lon, y = lat)) + geom_sf(@aes(fill = name)) + labs(x="", y=""))
    @test plot_will_render(p + coord_flip())
    @test plot_will_render(ggplot(squares) + geom_sf(@aes(fill = v), color="white") + scale_fill_viridis_c())
    @test plot_will_render(p + coord_polar())

    # every facet has its own shapes, and the same scale
    f = TidierPlots.as_GridLayout(ggplot(squares) + geom_sf(@aes(fill = name)) + facet_wrap(:name))
    panels = [a for (_, a) in f.content[1][2].content if a isa Makie.BlockSpec && a.type == :Axis]
    @test [length(only(a.plots).args[1]) for a in panels] == [1, 2, 1]
    @test length(unique(first(only(a.plots).kwargs[:color]) for a in panels)) == 3

    # alpha is for the inside
    faded = only(drawn(ggplot(squares) + geom_sf(fill="red", color="blue", alpha=0.5, linewidth=2)))
    @test all(==(RGBAf(1, 0, 0, 0.5)), faded.kwargs[:color])
    @test all(==(RGBAf(0, 0, 1, 1)), faded.kwargs[:strokecolor])
    @test faded.kwargs[:strokewidth] == 2
end

@testitem "geom_sf with every type of geometry" setup = [TidierPlotsSetup, MapSetup] begin
    df = DataFrame(k=["d", "a", "b", "c", "e"], geom=[
        GI.Polygon([square(0, 0, 3)]), GI.LineString([(0, 0), (4, 4)]), GI.MultiPoint([(1, 2), (3.5, 1)]),
        GI.GeometryCollection([GI.Point(4, 0), GI.MultiLineString([[(3, 0), (5, 2)], [(3, 1), (5, 3)]])]), missing])
    p = ggplot(df) + geom_sf(@aes(color = k), size=20)
    polygons, lines, points = drawn(p)
    @test [q.type for q in (polygons, lines, points)] == [:Poly, :Lines, :Scatter]
    @test count(isnan, lines.args[1]) == 3
    @test points.args == [[1, 3.5, 4], [2, 1, 0]]
    @test points.kwargs[:markersize] == 20
    # a row has one color, also if its parts are drawn in different ways
    @test points.kwargs[:color][3] == last(lines.kwargs[:color])
    @test plot_will_render(p)

    # keys look like the data
    key(p) = first(first(TidierPlots.as_GridLayout(p).content[2][2].content[1][2].kwargs[:entrygroups])[2]).elements[1]
    @test key(ggplot(df[2:2, :]) + geom_sf(@aes(color = k, linetype = k))) isa Makie.LineElement
    @test key(ggplot(df[3:3, :]) + geom_sf(@aes(color = k))) isa Makie.MarkerElement
    # a width for each row
    widths = drawn(ggplot(DataFrame(w=[1, 2, 2], geometry=[GI.LineString([(0, i), (1, i)]) for i in 1:3])) +
        geom_sf(@aes(linewidth = w)) + scale_linewidth())
    @test [q.kwargs[:linewidth] for q in widths] == [1, 5]

    both = only(drawn(ggplot(df[3:3, :]) + geom_sf(fill="red", color="blue")))
    @test all(==(RGBAf(1, 0, 0, 1)), both.kwargs[:color])
    @test all(==(RGBAf(0, 0, 1, 1)), both.kwargs[:strokecolor])

    # geometries of Makie
    makie = DataFrame(shape=[Makie.Polygon(Point2f[(0, 0), (1, 0), (0, 1)])])
    @test plot_will_render(ggplot(makie) + geom_sf())

    @test_throws ArgumentError draw_ggplot(ggplot(penguins) + geom_sf())
    @test_throws ArgumentError draw_ggplot(ggplot(penguins) + geom_sf(@aes(geometry = species)))
end

@testitem "ratio of maps" setup = [TidierPlotsSetup, MapSetup] begin
    lonlat = copy(squares)
    TidierPlots.DataFrames.metadata!(lonlat, "GEOINTERFACE:crs", (; val="+proj=longlat +datum=WGS84"); style=:note)
    aspect(p) = axis_of(p).kwargs[:aspect]
    p = ggplot(lonlat) + geom_sf()
    expected = 5 / 3 * cosd(51.5)
    @test aspect(p).aspect ≈ expected
    @test aspect(p + coord_flip()).aspect ≈ 1 / expected
    @test aspect(p + coord_fixed()) == DataAspect()
    @test aspect(p + coord_cartesian(xlim=(0, 2), ylim=(50, 52))).aspect ≈ cosd(51)
    @test aspect(ggplot(squares) + geom_sf() + coord_fixed(ratio=2, xlim=(0, 2), ylim=(50, 51))).aspect ≈ 1

    @test TidierPlots.is_geographic((; val=(4326,)))
    @test TidierPlots.is_geographic((; val="GEOGCS[\"WGS 84\"]"))
    @test !TidierPlots.is_geographic((; val=(3857,)))
    @test !TidierPlots.is_geographic((; val="PROJCS[\"a\", GEOGCS[\"WGS 84\"]]"))
    @test !TidierPlots.is_geographic(nothing)
end
