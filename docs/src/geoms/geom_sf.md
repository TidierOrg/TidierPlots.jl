# geom_sf

Draws maps from a column of geometries. Points, lines, polygons, their multi-part versions and collections can be mixed in one column.

Any geometry that supports [GeoInterface.jl](https://github.com/JuliaGeo/GeoInterface.jl) can be used, such as those from GeoJSON.jl, Shapefile.jl, NaturalEarth.jl, ArchGDAL.jl and GeoDataFrames.jl. For example, this draws a map of the world:

```julia
using TidierPlots, DataFrames, NaturalEarth

world = DataFrame(naturalearth("admin_0_countries", 110))

ggplot(world) + geom_sf(@aes(fill = CONTINENT))
```

## Polygons

The column of geometries is found automatically. Use `aes(geometry = ...)` if there is more than one.

```@example geom_sf
using TidierPlots, DataFrames
import GeoInterface as GI

square(x, y, w = 1) = [(x, y), (x + w, y), (x + w, y + w), (x, y + w), (x, y)]

regions = DataFrame(
    name = ["a", "b", "c"],
    value = [1.0, 5.0, 9.0],
    geometry = [
        GI.Polygon([square(0, 0, 3), square(1, 1)]), # with a hole
        GI.MultiPolygon([[square(3, 0)], [square(3, 2)]]),
        GI.Polygon([square(4, 1)])
    ])

ggplot(regions) + geom_sf(@aes(fill = name))
```

`fill` is the inside of polygons, and `color` and `linewidth` are for the outline:

```@example geom_sf
ggplot(regions, @aes(fill = value)) +
    geom_sf(color = "white", linewidth = 2) +
    scale_fill_viridis_c()
```

## Layers and facets

Other geoms can be added, with `x` and `y` in the units of the map:

```@example geom_sf
roads = DataFrame(road = ["north", "south"],
    geometry = [GI.LineString([(0, 3), (2, 2), (5, 2)]), GI.LineString([(0, 0), (2, 0.5), (4, 0)])])
cities = DataFrame(x = [2, 4.5], y = [2, 1.5])

ggplot(regions) + geom_sf() +
    geom_sf(@aes(color = road), data = roads, linewidth = 3) +
    geom_point(@aes(x = x, y = y), data = cities, size = 15)
```

```@example geom_sf
ggplot(regions) + geom_sf(@aes(fill = name)) + facet_wrap(:name)
```

## Coordinates

One unit is as long on the x axis as on the y axis. If the data is known to be in longitude and latitude, this is corrected for the latitude in the middle of the map. Use `coord_fixed(ratio = ...)` to choose another ratio, and `coord_cartesian(xlim = ..., ylim = ...)` to zoom in.

Coordinates are not projected. If layers have different coordinate reference systems, project them to the same one first, for example with GeometryOps.jl.
