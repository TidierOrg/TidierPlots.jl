# Continuous colour bar guide

Colour bar guide shows continuous colour scales mapped onto values. Colour bar is available with [`scale_fill_*`](scale_colour_continuous.md) and `scale_colour_*`.

## Usage

```@docs
guide_colorbar
```

## Examples

```@setup guide_colourbar
using Main.ExampleData
```

```@example guide_colourbar
df = DataFrame([(X1 = a, X2 = b, value = a * b) for a in 1:10 for b in 1:10])
p1 = ggplot(df, @aes(X1, X2)) + geom_tile(@aes(fill = value))
p1 + guides(fill = guide_colourbar(title = "Product"))
```

Position and direction:

```@example guide_colourbar
p1 + guides(fill = guide_colourbar(position = "bottom", direction = "horizontal"))
```

Few colours, and small values at the top:

```@example guide_colourbar
p1 + guides(fill = guide_colourbar(nbin = 8, reverse = true))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`guide_colourbar`](https://ggplot2.tidyverse.org/reference/guide_colourbar.html)
