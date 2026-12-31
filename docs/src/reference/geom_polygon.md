# Polygons

Polygons are very similar to paths (as drawn by `geom_path()`) except that the start and end points are connected and the inside is coloured by `fill`. The `group` aesthetic determines which cases are connected together into a polygon.

## Usage

```@docs
geom_polygon
```

## Examples

```@setup geom_polygon
using Main.ExampleData
```

When using `geom_polygon()`, you will typically need two data frames: one contains the coordinates of each polygon (positions), and the other the values associated with each polygon (values). An id variable links the two together.

```@example geom_polygon
ids = ["1.1", "2.1", "1.2", "2.2", "1.3", "2.3"]
values = DataFrame(id = ids, value = [3, 3.1, 3.1, 3.2, 3.15, 3.5])
positions = DataFrame(
    id = repeat(ids, inner = 4),
    x = [2, 1, 1.1, 2.2, 1, 0, 0.3, 1.1, 2.2, 1.1, 1.2, 2.5, 1.1, 0.3, 0.5, 1.2, 2.5, 1.2, 1.3, 2.7, 1.2, 0.5, 0.6, 1.3],
    y = [-0.5, 0, 1, 0.5, 0, 0.5, 1.5, 1, 0.5, 1, 2.1, 1.7, 1, 1.5, 2.2, 2.1, 1.7, 2.1, 3.2, 2.8, 2.1, 2.2, 3.3, 3.2]
)
# currently we need to manually merge the two together
datapoly = leftjoin(positions, values, on = :id)
p = ggplot(datapoly, @aes(x = x, y = y)) + geom_polygon(@aes(fill = value, group = id))
p
```

Add other layers on top:

```@example geom_polygon
stream = DataFrame(x = cumsum(rand(50)) ./ 10, y = cumsum(randn(50)) ./ 10 .+ 1)
p + geom_line(@aes(x = x, y = y), data = stream, colour = "grey30", linewidth = 5)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_polygon`](https://ggplot2.tidyverse.org/reference/geom_polygon.html)
