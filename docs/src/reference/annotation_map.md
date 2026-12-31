# Annotation: a map

Display a fixed map on a plot. This function predates the `geom_sf()` framework and does not work with sf geometry columns as input. However, it can be used in conjunction with `geom_sf()` layers and/or `coord_sf()`.

## Usage

```@docs
annotation_map
```

## Examples

```@setup annotation_map
using Main.ExampleData
```

```@example annotation_map
cities = DataFrame(name = ["Rome", "Milan", "Naples"], long = [12.5, 9.2, 14.3], lat = [41.9, 45.5, 40.9])
p = ggplot(cities, @aes(x = long, y = lat)) +
    annotation_map(italy, fill = "antiquewhite", colour = "darkgrey") +
    geom_point(color = "blue") +
    geom_text(@aes(label = name), hjust = 1.2, color = "blue") +
    xlim(5, 20) + ylim(36, 48)
p
```

```@example annotation_map
p + coord_map("albers", lat0 = 38, lat1 = 46)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`annotation_map`](https://ggplot2.tidyverse.org/reference/annotation_map.html)
