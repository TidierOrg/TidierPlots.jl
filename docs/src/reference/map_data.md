# Create a data frame of map data

Turn a map with a column of geometries into a data frame suitable for plotting with [`geom_polygon()`](geom_polygon.md) or [`geom_map()`](geom_map.md).

## Usage

```@docs
map_data
```

## Examples

```@setup map_data
using Main.ExampleData
```

```@example map_data
northern = map_data(world_sf, id = :NAME, region = ["Norway", "Sweden", "Finland", "Denmark"])
ggplot(northern, @aes(long, lat, group = group)) +
    geom_polygon(@aes(fill = region), colour = "white") +
    coord_map(xlim = (4, 32), ylim = (54, 72))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`map_data`](https://ggplot2.tidyverse.org/reference/map_data.html)
