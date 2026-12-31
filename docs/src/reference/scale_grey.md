# Sequential grey colour scales

Based on `grey.colors()` in R. This is black and white equivalent of [`scale_colour_gradient()`](scale_gradient.md).

## Usage

```@docs
scale_color_hue
```

## Examples

```@setup scale_grey
using Main.ExampleData
```

```@example scale_grey
p = ggplot(mtcars, @aes(mpg, wt)) + geom_point(@aes(colour = string(cyl)))
p + scale_colour_grey()
```

```@example scale_grey
p + scale_colour_grey(stop = 0)
```

You may want to turn off the pale grey background with this scale:

```@example scale_grey
p + scale_colour_grey() + theme_bw()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_grey`](https://ggplot2.tidyverse.org/reference/scale_grey.html)
