# Voronoi diagrams

Divides the plane into the regions that are closest to each of the points.

## Usage

```@docs
geom_voronoi
```

## Examples

```@setup geom_voronoi
using Main.ExampleData
```

```@example geom_voronoi
df = DataFrame(x = rand(20), y = rand(20), g = rand(["a", "b", "c"], 20))
ggplot(df, @aes(x, y)) + geom_voronoi(@aes(fill = g)) + geom_point(color = "black")
```

The data in these examples is described in [Example data](data.md).
