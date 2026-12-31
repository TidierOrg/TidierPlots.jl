# Map projections

`coord_map()` projects a portion of the earth, which is approximately spherical, onto a flat 2D plane. Map projections do not, in general, preserve straight lines, so this requires considerable computation. `coord_quickmap()` is a quick approximation that does preserve straight lines. It works best for smaller areas closer to the equator.

`coord_map()` is superseded by [`coord_sf()`](ggsf.md) for data with a coordinate reference system.

## Usage

```@docs
coord_map
coord_quickmap
```

## Examples

```@setup coord_map
using Main.ExampleData
```

```@example coord_map
p = ggplot(italy, @aes(long, lat, group = group)) +
    geom_polygon(fill = "white", colour = "black")
p
```

With correct mercator projection:

```@example coord_map
p + coord_map()
```

With the aspect ratio approximation:

```@example coord_map
p + coord_quickmap()
```

```@example coord_map
p + coord_map("azequalarea", orientation = (42, 12, 0))
```

A map of the world. Lines are cut where the globe is.

```@example coord_map
world = map_data(world_sf, id = :NAME)
worldmap = ggplot(world, @aes(long, lat, group = group)) + geom_path()
worldmap + coord_map("mollweide")
```

```@example coord_map
worldmap + coord_map("orthographic", orientation = (41, -74, 0))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`coord_map`](https://ggplot2.tidyverse.org/reference/coord_map.html)
