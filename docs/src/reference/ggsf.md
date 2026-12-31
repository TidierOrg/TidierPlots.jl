# Visualise sf objects

These functions draw maps from a column of geometries. `geom_sf()` draws points, lines and polygons, `geom_sf_text()` and `geom_sf_label()` add names, and `coord_sf()` chooses the coordinate reference system.

Any geometry that supports [GeoInterface.jl](https://github.com/JuliaGeo/GeoInterface.jl) can be used, such as the ones that are read by GeoJSON.jl, Shapefile.jl, NaturalEarth.jl, ArchGDAL.jl and GeoDataFrames.jl. To change the coordinate reference system, load Proj.jl.

## Usage

```@docs
geom_sf
stat_sf_coordinates
coord_sf
```

## Examples

```@setup ggsf
using Main.ExampleData
```

The column of geometries is found automatically:

```@example ggsf
ggplot(world_sf) + geom_sf(@aes(fill = CONTINENT))
```

Without a mapping, `fill` is the inside of polygons, and `colour` and `linewidth` are for the outline:

```@example ggsf
africa = world_sf[world_sf.CONTINENT .== "Africa", :]
p = ggplot(africa) + geom_sf(@aes(fill = POP_EST), colour = "white") + scale_fill_viridis_c(trans = "log10")
p
```

Names are placed inside of the polygons:

```@example ggsf
ggplot(africa) + geom_sf() + geom_sf_text(@aes(label = ISO_A3), size = 9)
```

Use another coordinate reference system:

```@example ggsf
using Proj
ggplot(world_sf) + geom_sf(fill = "white") + coord_sf(crs = "+proj=robin")
```

```@example ggsf
ggplot(world_sf) + geom_sf(fill = "white") + coord_sf(crs = "+proj=ortho +lat_0=40 +lon_0=-30")
```

If you are using longitude and latitude for other layers or for limits, choose them with `default_crs`:

```@example ggsf
cities = DataFrame(name = ["Amsterdam", "Berlin"], long = [4.9, 13.4], lat = [52.4, 52.5])
ggplot(world_sf) +
    geom_sf(fill = "white") +
    geom_point(@aes(long, lat), data = cities, colour = "red", size = 12, inherit_aes = false) +
    coord_sf(crs = 3035, default_crs = 4326, xlim = (-10, 30), ylim = (35, 65))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [ggsf](https://ggplot2.tidyverse.org/reference/ggsf.html), [`stat_sf_coordinates`](https://ggplot2.tidyverse.org/reference/stat_sf_coordinates.html)
