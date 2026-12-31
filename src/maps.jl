# maps from tables of polygons, and projections

# Every projection turns a latitude φ and longitude λ (radians, with the middle at 0) into x and y. The first number of the ones
# below is how many parameters they have
_azimuthal(radius) = () -> (φ, λ) -> (r = radius(φ); (r * sin(λ), -r * cos(λ)))
_conic(n, radius, r0) = (φ, λ) -> (r = radius(φ); (r * sin(n * λ), r0 - r * cos(n * λ)))

function _albers(a, b)
    n = (sin(a) + sin(b)) / 2
    c = cos(a)^2 + 2n * sin(a)
    radius(φ) = sqrt(max(c - 2n * sin(φ), 0)) / n
    return _conic(n, radius, radius((a + b) / 2))
end

function _lambert(a, b)
    t(φ) = tan(π / 4 + φ / 2)
    n = a ≈ b ? sin(a) : log(cos(a) / cos(b)) / log(t(b) / t(a))
    f = cos(a) * t(a)^n / n
    radius(φ) = abs(φ) > 1.57 ? (φ * n > 0 ? 0.0 : NaN) : f / t(φ)^n
    return _conic(n, radius, radius((a + b) / 2))
end

function _simpleconic(a, b)
    n = a ≈ b ? sin(a) : (cos(a) - cos(b)) / (b - a)
    g = cos(a) / n + a
    return _conic(n, φ -> g - φ, g - (a + b) / 2)
end

function _mollweide(φ, λ)
    θ = φ
    for _ in 1:50
        abs(φ) > 1.5707 && (θ = sign(φ) * π / 2; break)
        step = (2θ + sin(2θ) - π * sin(φ)) / (2 + 2cos(2θ))
        θ -= step
        abs(step) < 1e-10 && break
    end
    return 2sqrt(2) / π * λ * cos(θ), sqrt(2) * sin(θ)
end

function _gilbert(φ, λ)
    ψ, μ = asin(clamp(tan(φ / 2), -1, 1)), λ / 2
    return cos(ψ) * sin(μ), sin(ψ)
end

_bonne(a) = abs(a) < 1e-6 ? (φ, λ) -> (λ * cos(φ), φ) :
            (φ, λ) -> (r = cot(a) + a - φ; e = λ * cos(φ) / r; (r * sin(e), cot(a) - r * cos(e)))

const _projections = Dict{String,Tuple{Int,Function}}(
    "mercator" => (0, () -> (φ, λ) -> (λ, abs(φ) > 1.55 ? NaN : asinh(tan(φ)))),
    "rectangular" => (1, a -> (φ, λ) -> (λ * cos(a), φ)),
    "cylindrical" => (0, () -> (φ, λ) -> (λ, abs(φ) > 1.4 ? NaN : tan(φ))),
    "cylequalarea" => (1, a -> (φ, λ) -> (λ * cos(a), sin(φ) / cos(a))),
    "sinusoidal" => (0, () -> (φ, λ) -> (λ * cos(φ), φ)),
    "mollweide" => (0, () -> _mollweide),
    "gilbert" => (0, () -> _gilbert),
    "bonne" => (1, _bonne),
    "albers" => (2, _albers),
    "lambert" => (2, _lambert),
    "simpleconic" => (2, _simpleconic),
    "conic" => (1, a -> _conic(sin(a), φ -> abs(φ - a) > 1.2 ? NaN : cot(a) - tan(φ - a), cot(a))),
    "orthographic" => (0, _azimuthal(φ -> φ < -1e-9 ? NaN : cos(φ))),
    "stereographic" => (0, _azimuthal(φ -> φ < -1.2 ? NaN : 2tan(π / 4 - φ / 2))),
    "gnomonic" => (0, _azimuthal(φ -> φ < 0.3 ? NaN : cot(φ))),
    "azequalarea" => (0, _azimuthal(φ -> 2sin(π / 4 - φ / 2))),
    "azequidistant" => (0, _azimuthal(φ -> π / 2 - φ)))

const _parallels = (:lat0, :lat1)

struct MapProjection
    name::String
    formula::Function
    orientation::Union{Nothing,NTuple{3,Float64}}
    # whether both sides of the map are the same place
    wraps::Bool
end

function map_projection(name, orientation, options)
    found = filter(startswith(lowercase(string(name))), collect(keys(_projections)))
    lowercase(string(name)) in found && (found = [lowercase(string(name))])
    length(found) == 1 || throw(ArgumentError("There is no projection \"$name\". Choose one of $(join(sort(collect(keys(_projections))), ", ")), or use a function."))
    n, make = _projections[only(found)]
    unknown = setdiff(keys(options), _parallels[1:n])
    isempty(unknown) || throw(ArgumentError("The projection \"$(only(found))\" has no argument $(join(unknown, ", "))"))
    defaults = (; rectangular=(0,), cylequalarea=(0,))
    parameters = map(1:n) do i
        default = get(defaults, Symbol(only(found)), ())
        haskey(options, _parallels[i]) || i <= length(default) || throw(ArgumentError("The projection \"$(only(found))\" needs $(join(_parallels[1:n], " and "))"))
        Float64(deg2rad(get(() -> default[i], options, _parallels[i])))
    end
    isnothing(orientation) || length(orientation) == 3 || throw(ArgumentError("orientation needs a latitude, a longitude and a rotation"))
    round_ = only(found) in ("orthographic", "stereographic", "gnomonic", "azequalarea", "azequidistant")
    return MapProjection(only(found), make(parameters...), isnothing(orientation) ? nothing : Float64.(Tuple(orientation)), !round_)
end

# the latitude and longitude as seen from another north pole
function turn_globe(lon, lat, (pole_lat, pole_lon, rotation))
    φ, d, p = deg2rad(lat), deg2rad(lon - pole_lon), deg2rad(pole_lat)
    pole_lat == 90 && return φ, rem2pi(d - deg2rad(rotation), RoundNearest)
    turned = asin(clamp(sin(p) * sin(φ) + cos(p) * cos(φ) * cos(d), -1, 1))
    λ = atan(cos(φ) * sin(d), sin(p) * cos(φ) * cos(d) - cos(p) * sin(φ))
    return turned, rem2pi(λ - deg2rad(rotation), RoundNearest)
end

# functions that place a point, and that say whether a line between two points leaves the map on one side
function place_functions(p::MapProjection, middle)
    orientation = something(p.orientation, (90.0, 0.0, middle))
    place(q) = abs(q[2]) > 90.0001 ? Point2f(NaN) : Point2f(p.formula(turn_globe(q[1], q[2], orientation)...)...)
    breaks(a, b) = p.wraps && all(isfinite, a) && all(isfinite, b) &&
                   abs(turn_globe(a[1], a[2], orientation)[2] - turn_globe(b[1], b[2], orientation)[2]) > π
    return place, breaks
end
place_functions(f, _) = (function (q)
    out = f(q[1], q[2])
    p = Point2f(out[1], out[2])
    all(isfinite, p) ? p : Point2f(NaN)
end, (a, b) -> false)

"""
    coord_map(projection = "mercator"; orientation = nothing, xlim = nothing, ylim = nothing, ...)
    coord_map(plot::GGPlot, projection; ...)

Draw a map with a projection. `x` and `y` are the longitude and the latitude in degrees. Lines are curved where the projection does
that. For small regions, [`coord_quickmap`](@ref) is a faster approximation, and geometries with a coordinate reference system can
use [`coord_sf`](@ref).

# Arguments

- `projection`: one of
    - "mercator", "rectangular" (`lat0`), "cylindrical", "cylequalarea" (`lat0`), "sinusoidal", "mollweide", "gilbert"
    - "albers", "lambert" and "simpleconic" (`lat0` and `lat1`), "conic" and "bonne" (`lat0`)
    - "orthographic", "stereographic", "gnomonic", "azequalarea", "azequidistant"
    - a function of the longitude and latitude that returns both coordinates, such as a `Proj.Transformation`
- `lat0`, `lat1`: the latitudes that some projections need
- `orientation`: the latitude and longitude of the point that is used as the north pole, and the rotation around it. The
  default is `(90, 0, middle)`, where `middle` is the longitude in the middle of the map. For round maps such as "orthographic", the
  first two numbers are the center of the map
- `xlim`, `ylim`: limits in degrees

# Details

Polygons that cross the edge of the map, such as countries that are partly on the other side of the globe, are not cut there
and can have the wrong shape. Use [`geom_path`](@ref) to draw such outlines.

# Examples

```julia
italy = DataFrame(long = [7, 13, 18, 16, 8], lat = [44, 47, 40, 38, 44]);
p = ggplot(italy, @aes(long, lat)) + geom_polygon(fill = "white", color = "black")

p + coord_map()
p + coord_map("albers", lat0 = 38, lat1 = 46)
p + coord_map("orthographic", orientation = (41, 12, 0))
```
"""
function coord_map(projection="mercator"; orientation=nothing, xlim=nothing, ylim=nothing, kwargs...)
    if projection isa Union{AbstractString,Symbol}
        projection = map_projection(projection, orientation, Dict{Symbol,Any}(kwargs))
    elseif !isempty(kwargs) || !isnothing(orientation)
        throw(ArgumentError("A projection that is a function has no other arguments."))
    end
    return _coord(kind=:map, projection=projection, xlim=_limit(xlim), ylim=_limit(ylim))
end
coord_map(plot::GGPlot, args...; kwargs...) = plot + coord_map(args...; kwargs...)

"""
    coord_quickmap(; xlim = nothing, ylim = nothing)
    coord_quickmap(plot::GGPlot; ...)

Use an aspect ratio that is right for the middle of a map in degrees of longitude and latitude. This approximates
[`coord_map`](@ref) for regions that are small, or close to the equator.

# Examples

```julia
italy = DataFrame(long = [7, 13, 18, 16, 8], lat = [44, 47, 40, 38, 44]);
ggplot(italy, @aes(long, lat)) + geom_polygon(fill = "white", color = "black") + coord_quickmap()
```
"""
coord_quickmap(; xlim=nothing, ylim=nothing) = _coord(ratio=:map, xlim=_limit(xlim), ylim=_limit(ylim))
coord_quickmap(plot::GGPlot; kwargs...) = plot + coord_quickmap(; kwargs...)

# where the line through `points` crosses the value `at` of coordinate `i`, for lines on a map
function crossing(points, i, at, (lo, hi))
    for (p, q) in zip(points, points[2:end])
        all(isfinite, p) && all(isfinite, q) || continue
        (p[i] - at) * (q[i] - at) <= 0 && p[i] != q[i] || continue
        where_ = p[3-i] + (at - p[i]) / (q[i] - p[i]) * (q[3-i] - p[3-i])
        lo <= where_ <= hi && return where_
    end
    return nothing
end

"""
Internal function. An axis on which lines of longitude and latitude are drawn as a grid. `place` and `breaks` are as in
[`bend_layer`](@ref), and `box` can give the limits in the units of the projection. `content` has plots that are in these units already.
"""
function map_axis(layers, place, breaks, ranges, opt::Dict, look; format=string, box=nothing, content=Makie.PlotSpec[])
    (x0, x1), (y0, y1) = ranges
    if isnothing(box)
        corners = filter(p -> all(isfinite, p), [place(Point2d(x, y)) for x in range(x0, x1; length=60) for y in range(y0, y1; length=60)])
        isempty(corners) && throw(ArgumentError("Nothing on this map can be seen with this projection."))
        box = extrema(first, corners), extrema(last, corners)
    end
    (u0, u1), (v0, v1) = box
    pad = 0.001 * max(u1 - u0, v1 - v0)
    u0, u1, v0, v1 = u0 - pad, u1 + pad, v0 - pad, v1 + pad

    # the grid covers the whole panel, which has more than the limits if it is curved
    wide = (max(min(x0, -180), x0 - (x1 - x0) / 2), min(max(x1, 180), x1 + (x1 - x0) / 2))
    wide[2] - wide[1] > 360 && (wide = (x0, x1))
    tall = (max(min(y0, -90), y0 - (y1 - y0) / 2), min(max(y1, 90), y1 + (y1 - y0) / 2))
    function breaks_of(key, (lo, hi), (low, high), k)
        formatter = get(opt, Symbol(key, :tickformat), Makie.automatic)
        given = get(opt, Symbol(key, :ticks), nothing)
        given isa Tuple && return collect(given[1]), collect(Any, given[2])
        if given isa AbstractVector{<:Real}
            at = collect(Float64, given)
        else
            at = Float64.(first(Makie.get_ticks(something(given, Makie.WilkinsonTicks(k; k_min=3)), identity, Makie.automatic, lo, hi)))
            steps = diff(at)
            if length(steps) > 0 && all(s -> isapprox(s, steps[1]; rtol=1e-6), steps)
                at = [at[1] + steps[1] * n for n in ceil(Int, (low - at[1]) / steps[1]):floor(Int, (high - at[1]) / steps[1])]
            end
        end
        texts = formatter === Makie.automatic ? Any[format(v, key) for v in round.(at; digits=8)] : collect(Any, Makie.get_ticklabels(formatter, at))
        return at, texts
    end
    xv, xl = breaks_of(:x, (x0, x1), wide, x1 - x0 > 180 ? 8 : 5)
    yv, yl = breaks_of(:y, (y0, y1), tall, 5)

    plots = Makie.PlotSpec[]
    steps(lo, hi) = range(lo, hi; length=201)
    meridians = [[place(Point2d(x, y)) for y in steps(tall...)] for x in xv]
    parallels = map(yv) do y
        line = [Point2d(x, y) for x in steps(wide...)]
        out = [place(line[1])]
        for (p, q) in zip(line, line[2:end])
            breaks(p, q) && push!(out, Point2f(NaN))
            push!(out, place(q))
        end
        out
    end
    for (lines, prefix) in ((meridians, :x), (parallels, :y))
        look(Symbol(prefix, :gridvisible), true) || continue
        for l in lines
            push!(plots, Makie.PlotSpec(:Lines, l; color=look(Symbol(prefix, :gridcolor), RGBA(0, 0, 0, 0.12)), linewidth=look(Symbol(prefix, :gridwidth), 1)))
        end
    end
    foreach(l -> append!(plots, bend_layer(l, place, ranges; breaks)), layers)
    append!(plots, content)

    # labels are where the grid meets the axes. Parallels of round maps don't, and get theirs at the same height
    function ticks(lines, labels, i, at, limits)
        places = Float64[]
        shown = Any[]
        for (l, text) in zip(lines, labels)
            p = crossing(l, i, at, limits)
            if isnothing(p) && i == 1
                inside = filter(q -> all(isfinite, q) && u0 <= q[1] <= u1 && v0 <= q[2] <= v1, l)
                isempty(inside) || (p = argmin(first, inside)[2])
            end
            isnothing(p) || any(q -> abs(q - p) < 1e-3 * (limits[2] - limits[1]), places) && continue
            isnothing(p) && continue
            push!(places, p)
            push!(shown, text)
        end
        order = sortperm(places)
        return places[order], [shown[j] for j in order]
    end
    options = Dict{Symbol,Any}(k => v for (k, v) in opt if !(k in (:limits, :aspect, :xscale, :yscale, :xreversed, :yreversed)) &&
                               !endswith(string(k), "ticks") && !endswith(string(k), "tickformat") && !occursin("gridvisible", string(k)))
    return Makie.SpecApi.Axis(; plots=plots, options..., aspect=DataAspect(), limits=((u0, u1), (v0, v1)),
        xticks=ticks(meridians, xl, 2, v0 + pad / 2, (u0, u1)), yticks=ticks(parallels, yl, 1, u0 + pad / 2, (v0, v1)),
        xgridvisible=false, ygridvisible=false, xminorgridvisible=false, yminorgridvisible=false)
end

plain_degrees(v, _) = isinteger(v) ? string(Int(v)) : string(v)

_map_ids = (:region, :id, :map_id, :name, :NAME, :Name, :group)

function map_id_column(df, id, needed=true)
    if !isnothing(id)
        hasproperty(df, Symbol(id)) || throw(ArgumentError("The map has no column $id. It has $(join(names(df), ", "))."))
        return Symbol(id)
    end
    i = findfirst(c -> hasproperty(df, c), _map_ids)
    isnothing(i) && needed && throw(ArgumentError("The map needs a column with the names of regions, such as \"region\" or \"id\"."))
    return isnothing(i) ? nothing : _map_ids[i]
end

"""
    map_data(map; id = nothing, region = nothing)

Turn a map into a DataFrame with one row for each corner of its polygons and lines, and the columns `long`, `lat`, `group` (one for each
polygon), `order`, and `region`. `map` is a table with a column of geometries, such as the ones of NaturalEarth.jl, GeoJSON.jl
or Shapefile.jl. No maps are included in TidierPlots.

# Arguments

- `id`: the column with the names of the regions. The default is the first of $(join(string.(_map_ids), ", ", " and ")) that exists
- `region`: names of the regions to include, or a `Regex`. The default is all of them

Holes in polygons are left out. Use [`geom_sf`](@ref) to draw them.

# Examples

```julia
using NaturalEarth

world = map_data(naturalearth("admin_0_countries", 110), id = :NAME);
ggplot(world, @aes(long, lat, group = group)) + geom_polygon(fill = "white", color = "black") + coord_map("mollweide")
```
"""
function map_data(map_; id=nothing, region=nothing)
    df = to_dataframe(map_)
    geometries = df[!, geometry_column(df)]
    column = map_id_column(df, id, false)
    names_ = isnothing(column) ? string.(1:nrow(df)) : df[!, column]
    wanted(name) = isnothing(region) || !ismissing(name) && (region isa Regex ? occursin(region, string(name)) : region isa AbstractVector ? name in region : name == region)
    out = DataFrame(long=Float64[], lat=Float64[], group=Int[], order=Int[], region=eltype(names_)[])
    group = 0
    for (g, name) in zip(geometries, names_)
        _no_geometry(g) || !wanted(name) && continue
        _no_geometry(g) && continue
        parts = GeometryParts(g)
        for points in Iterators.flatten(((p.exterior for p in parts.polygons), parts.lines, isempty(parts.points) ? () : (parts.points,)))
            group += 1
            n = length(points)
            append!(out, DataFrame(long=first.(points), lat=last.(points), group=group, order=nrow(out) .+ (1:n), region=fill(name, n)))
        end
    end
    nrow(out) == 0 && throw(ArgumentError("The map has no such region."))
    return out
end

# the parts of each region of a map
function region_parts(map_, id)
    is_table(map_) || throw(ArgumentError("The map of geom_map should be a table, not a $(typeof(map_))"))
    df = to_dataframe(map_)
    column = map_id_column(df, id)
    x, y = (findfirst(c -> hasproperty(df, c), names_) for names_ in ((:long, :lon, :x), (:lat, :y)))
    out = Dict{String,GeometryParts}()
    if isnothing(x) || isnothing(y)
        col = geometry_column(df)
        for r in eachrow(df)
            _no_geometry(r[col]) || ismissing(r[column]) || add_parts!(get!(() -> GeometryParts([], [], []), out, string(r[column])), GeoInterface.trait(r[col]), r[col])
        end
        return out
    end
    x, y = (:long, :lon, :x)[x], (:lat, :y)[y]
    by = hasproperty(df, :group) && column != :group ? [column, :group] : [column]
    for part in groupby(df, by; sort=false)
        nrow(part) > 2 && push!(get!(() -> GeometryParts([], [], []), out, string(part[1, column])).polygons, Makie.Polygon(Point2d.(part[!, x], part[!, y])))
    end
    return out
end

function handle_map(aes_dict, args_dict, required_aes, plot_data)
    haskey(args_dict, "map") || throw(ArgumentError("geom_map needs a map: a table with the columns long, lat (or x, y) and region (or id), or with a column of geometries."))
    regions = region_parts(pop!(args_dict, "map"), pop!(args_dict, "id", nothing))
    ids = [ismissing(v) ? "" : string(v) for v in evaluate_aes(aes_dict[:map_id], plot_data)]
    keep = findall(i -> haskey(regions, i), ids)
    isempty(keep) && throw(ArgumentError("No map_id is in the map. The map has $(join(first(sort(collect(keys(regions))), 5), ", ")), …"))
    missing_ = unique(ids[setdiff(1:length(ids), keep)])
    isempty(missing_) || @warn "Not in the map: $(join(first(missing_, 5), ", "))$(length(missing_) > 5 ? ", …" : "")"
    plot_data = plot_data[keep, :]
    plot_data[!, :__geometry] = GeometryParts[regions[i] for i in ids[keep]]
    aes_dict = Dict{Symbol,Pair}(k => v for (k, v) in aes_dict if !(k in _x_positions || k in _y_positions || k == :map_id))
    aes_dict[:geometry] = :__geometry => identity
    given(names_...) = any(n -> haskey(aes_dict, n) || haskey(args_dict, string(n)), names_)
    given(:fill) || (args_dict["fill"] = "grey20")
    given(:color, :colour) || (args_dict["color"] = :transparent)
    return aes_dict, args_dict, ["geometry"], plot_data
end

"""
    geom_map(aes(map_id = ...), map = ..., ...)
    geom_map(plot::GGPlot, aes(map_id = ...), map = ..., ...)

Draw a region of a map for every row of the data, for example to color them by a value.

# Required Aesthetics

- `map_id`: the names of regions

# Optional Aesthetics (see [`aes`](@ref))

- `fill`, `color` / `colour`, `alpha`, `linewidth`, `linetype`

# Arguments

- `map`: a table with one row for each corner of the regions, and the columns `long`, `lat` (or `x`, `y`), `region` (or `id`), and
  `group` for regions with several polygons. See [`map_data`](@ref). Tables with a column of geometries also work
- `id`: the column of the map with the names of regions, if it has another name

# Examples

```julia
values = DataFrame(id = ["a", "b"], value = [3, 5]);
positions = DataFrame(id = repeat(["a", "b"], inner = 4),
    x = [0, 1, 1, 0, 1, 2, 3, 1], y = [0, 0, 1, 1, 0, 0, 2, 1]);

ggplot(values, @aes(fill = value)) + geom_map(@aes(map_id = id), map = positions)
```
"""
geom_map = geom_template("geom_map", ["map_id"], :Geometry;
    pre_function=handle_map,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))

# issue 219
@testitem "maps" setup=[TidierPlotsSetup, MapSetup] begin
    place(name; orientation=(90, 0, 0), k...) = first(TidierPlots.place_functions(TidierPlots.map_projection(name, orientation, Dict(k...)), 0))
    @test place("mercator")((90, 45)) ≈ [π / 2, asinh(1)]
    @test place("sinusoidal")((90, 60)) ≈ [π / 4, π / 3]
    @test place("mollweide")((180, 0)) ≈ [2sqrt(2), 0]
    # the center is in the middle, north is up and east is right
    ny = place("orthographic", orientation=(41, -74, 0))
    @test isapprox(ny((-74, 41)), [0, 0]; atol=1e-6)
    @test ny((-74, 50))[2] > 0.1 && ny((-60, 41))[1] > 0.1
    @test all(isnan, ny((106, -41)))
    # conic projections: one unit is right at the standard parallels, and equal areas
    for name in ("albers", "lambert", "simpleconic")
        f = place(name, lat0=30, lat1=50)
        @test isapprox(sqrt(sum(abs2, f((0.01, 30)) - f((0, 30)))), deg2rad(0.01) * cosd(30); rtol=0.01)
        @test f((0, 60))[2] > f((0, 30))[2] && f((10, 40))[1] > 0
    end
    @test_throws ArgumentError coord_map("nope")
    @test_throws ArgumentError coord_map("albers")
    @test_throws ArgumentError coord_map("mercator", lat0=3)

    outline = DataFrame(long=[7, 13, 18, 16, 8], lat=[44, 47, 40, 38, 44], v=1:5, name=["a", "b", "c", "d", "e"])
    p = ggplot(outline, @aes(long, lat))
    all_geoms = p + geom_polygon(fill="white", color="black") + geom_path(@aes(color = v)) + geom_text(@aes(label = name)) +
        geom_segment(aes(xend=:lat, yend=:long), arrow=arrow()) + geom_hline(yintercept=42) + geom_rug() + geom_point(size=10)
    for c in (coord_map(), coord_map("albers", lat0=38, lat1=46), coord_map("ortho", orientation=(41, 12, 0)), coord_map("gilbert"),
        coord_map("conic", lat0=30), coord_map("bonne", lat0=40), coord_map((x, y) -> (x + y, y)), coord_quickmap(),
        coord_map(xlim=(0, 20), ylim=(30, 50)))
        @test plot_will_render(all_geoms + c)
        @test plot_will_render(all_geoms + c + facet_wrap(:name) + ggtitle("a map"))
    end
    axis = axis_of(p + geom_point() + coord_map())
    @test axis.kwargs[:xticks][2] == ["8", "10", "12", "14", "16", "18"] || length(axis.kwargs[:xticks][2]) > 2
    @test issorted(axis.kwargs[:yticks][1])

    # a line around the globe is cut
    lines = drawn(ggplot(DataFrame(long=[170, 190], lat=[0, 0]), @aes(long, lat)) + geom_line() + coord_map("mercator", orientation=(90, 0, 0)))
    @test any(p -> any(isnan, p), lines[end].args[1])

    values_ = DataFrame(id=["a", "b", "nope"], value=[3, 5, 1])
    corners = DataFrame(id=repeat(["a", "b"], inner=4), x=[0, 1, 1, 0, 1, 2, 3, 1], y=[0, 0, 1, 1, 0, 0, 2, 1])
    m = ggplot(values_, @aes(fill = value)) + geom_map(@aes(map_id = id), map=corners)
    @test (@test_logs (:warn, r"Not in the map: nope") match_mode = :any length(only(drawn(m)).args[1])) == 2
    @test_throws "No map_id" draw_ggplot(ggplot(values_[3:3, :]) + geom_map(@aes(map_id = id), map=corners))
    @test_throws "needs a map" draw_ggplot(ggplot(values_) + geom_map(@aes(map_id = id)))
    @test length(only(drawn(ggplot(squares) + geom_map(@aes(map_id = name, fill = v), map=squares))).args[1]) == 4

    data = map_data(squares)
    @test names(data) == ["long", "lat", "group", "order", "region"]
    @test unique(data.region) == ["a", "b", "c"] && maximum(data.group) == 4
    @test unique(map_data(squares, region="b").region) == ["b"]
    @test unique(map_data(squares, region=r"[bc]", id=:name).region) == ["b", "c"]
    @test_throws ArgumentError map_data(squares, id=:nope)
    @test plot_will_render(ggplot(squares) + geom_sf(@aes(fill = name)) + coord_map("albers", lat0=48, lat1=55))
end
