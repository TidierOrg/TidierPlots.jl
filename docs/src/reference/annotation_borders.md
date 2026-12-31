# Create a layer of map borders

This is a quick way to get map data to put on a plot. TidierPlots has no maps of its own, so the first argument is a map, for example from NaturalEarth.jl.

## Usage

```@docs
annotation_borders
```

## Examples

```@setup annotation_borders
using Main.ExampleData
```

```@example annotation_borders
cities = DataFrame(name = ["Rome", "Milan", "Naples"], long = [12.5, 9.2, 14.3], lat = [41.9, 45.5, 40.9], pop = [2.8, 1.4, 0.9])
ggplot(cities, @aes(long, lat)) +
    annotation_borders(italy) +
    geom_point(@aes(size = pop)) +
    scale_size_area() +
    coord_quickmap()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`annotation_borders`](https://ggplot2.tidyverse.org/reference/annotation_borders.html)
