# Shaded bands

`geom_hspan()` and `geom_vspan()` shade a range of the y or the x axis over the whole width or height of the plot.

## Usage

```@docs
geom_hspan
geom_vspan
```

## Examples

```@setup geom_hspan
using Main.ExampleData
```

```@example geom_hspan
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()
p + geom_vspan(xmin = 40, xmax = 45, fill = "orange", alpha = 0.3)
```

```@example geom_hspan
p + geom_hspan(ymin = 16, ymax = 18, fill = "steelblue", alpha = 0.3)
```

The data in these examples is described in [Example data](data.md).
