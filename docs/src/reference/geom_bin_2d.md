# Heatmap of 2d bin counts

Divides the plane into rectangles, counts the number of cases in each rectangle, and maps the number of cases to the fill of the rectangle. This is a useful alternative to `geom_point()` in the presence of overplotting. `geom_bin2d()` is another name for the same function.

## Computed variables
- `after_stat(count)`: number of points in the bin

## Usage

```@docs
geom_bin_2d
stat_bin_2d
```

## Examples

```@setup geom_bin_2d
using Main.ExampleData
```

```@example geom_bin_2d
d = ggplot(diamonds, @aes(x = carat, y = price))
d + geom_bin_2d()
```

You can control the size of the bins by specifying the number of bins in each direction:

```@example geom_bin_2d
d + geom_bin_2d(bins = 10)
```

```@example geom_bin_2d
d + geom_bin_2d(bins = (20, 10))
```

Or by specifying the width of the bins:

```@example geom_bin_2d
d + geom_bin_2d(binwidth = (0.1, 1000)) + scale_fill_viridis_c(option = "magma")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_bin_2d`](https://ggplot2.tidyverse.org/reference/geom_bin_2d.html)
