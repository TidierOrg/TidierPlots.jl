# Annotation: Custom content

This is a special geom intended for use as static annotations that are the same in every panel. These annotations will not affect scales (i.e. the x and y axes will not grow to cover the range of the content, and the content will not be modified by any ggplot settings or mappings).

## Usage

```@docs
annotation_custom
```

## Examples

```@setup annotation_custom
using Main.ExampleData
```

An inset plot:

```@example annotation_custom
df = DataFrame(x = 1:10, y = 1:10)
base = ggplot(df, @aes(x, y)) + geom_point() + theme_bw()
g = ggplot(DataFrame(x = 1, y = 1), @aes(x, y)) + geom_point()
base + annotation_custom(g, xmin = 1, xmax = 5, ymin = 6, ymax = 10)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`annotation_custom`](https://ggplot2.tidyverse.org/reference/annotation_custom.html)
