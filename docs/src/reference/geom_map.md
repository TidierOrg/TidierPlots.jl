# Polygons from a reference map

Display polygons as a map. This is meant as annotation, so it does not affect position scales. Note that this function predates the [`geom_sf()`](ggsf.md) framework.

## Usage

```@docs
geom_map
```

## Examples

```@setup geom_map
using Main.ExampleData
```

```@example geom_map
ids = ["1.1", "2.1", "1.2", "2.2"]
values = DataFrame(id = ids, value = [3, 3.1, 3.1, 3.2])
positions = DataFrame(
    id = repeat(ids, inner = 4),
    x = [2, 1, 1.1, 2.2, 1, 0, 0.3, 1.1, 2.2, 1.1, 1.2, 2.5, 1.1, 0.3, 0.5, 1.2],
    y = [-0.5, 0, 1, 0.5, 0, 0.5, 1.5, 1, 0.5, 1, 2.1, 1.7, 1, 1.5, 2.2, 2.1])
ggplot(values) + geom_map(@aes(map_id = id, fill = value), map = positions)
```

A real map, with one row of data for each country:

```@example geom_map
sizes = DataFrame(country = ["France", "Spain", "Italy", "Germany"], people = [68, 48, 59, 84])
ggplot(sizes, @aes(fill = people)) +
    geom_map(@aes(map_id = country), map = world_sf, id = :NAME, color = "white") +
    coord_quickmap(xlim = (-10, 20), ylim = (35, 56))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_map`](https://ggplot2.tidyverse.org/reference/geom_map.html)
