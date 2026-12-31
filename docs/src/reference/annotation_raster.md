# Annotation: high-performance rectangular tiling

This is a special version of `geom_raster()` optimised for static annotations that are the same in every panel. These annotations will not affect scales. This is useful for adding bitmap images to plots.

## Usage

```@docs
annotation_raster
```

## Examples

```@setup annotation_raster
using Main.ExampleData
```

```@example annotation_raster
rainbow = [Makie.HSV(h, 0.5, 0.9) for _ in 1:1, h in range(0, 360, length = 50)]
ggplot(mtcars, @aes(mpg, wt)) +
    geom_point() +
    annotation_raster(rainbow, xmin = 15, xmax = 20, ymin = 3, ymax = 4)
```

To fill up whole plot:

```@example annotation_raster
ggplot(mtcars, @aes(mpg, wt)) +
    annotation_raster(rainbow, xmin = -Inf, xmax = Inf, ymin = -Inf, ymax = Inf) +
    geom_point()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`annotation_raster`](https://ggplot2.tidyverse.org/reference/annotation_raster.html)
