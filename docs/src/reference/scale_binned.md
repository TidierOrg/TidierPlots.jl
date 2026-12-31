# Positional scales for binning continuous data (x & y)

`scale_x_binned()` and `scale_y_binned()` are scales that discretize continuous position data. You can use these scales to transform continuous inputs before using it with a geom that requires discrete positions.

## Usage

```@docs
scale_x_binned
```

## Examples

```@setup scale_binned
using Main.ExampleData
```

Create a histogram by binning the x-axis:

```@example scale_binned
ggplot(mtcars) + geom_bar(@aes(mpg)) + scale_x_binned()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_binned`](https://ggplot2.tidyverse.org/reference/scale_binned.html)
