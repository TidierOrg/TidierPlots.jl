# A binned version of `guide_legend`

This guide is a version of the [`guide_legend()`](guide_legend.md) guide for binned scales. It differs in that it places ticks correctly between the keys.

## Usage

```@docs
guide_legend
```

## Examples

```@setup guide_bins
using Main.ExampleData
```

```@example guide_bins
p = ggplot(mtcars) + geom_point(@aes(disp, mpg, size = hp)) + scale_size_binned()
# Standard look
p
```

```@example guide_bins
p + guides(size = guide_bins(title = "Horsepower", position = "left"))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`guide_bins`](https://ggplot2.tidyverse.org/reference/guide_bins.html)
