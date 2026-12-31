# Continuous and binned colour scales

The scales `scale_colour_continuous()` and `scale_fill_continuous()` are the default colour scales ggplot2 uses when continuous data values are mapped onto the `colour` or `fill` aesthetics, respectively. The scales `scale_colour_binned()` and `scale_fill_binned()` are equivalent scale functions that assign discrete color bins to the continuous values instead of using a continuous color spectrum.

In TidierPlots, the default palette is viridis.

## Usage

```@docs
scale_color_continuous
```

## Examples

```@setup scale_colour_continuous
using Main.ExampleData
```

```@example scale_colour_continuous
p = ggplot(mpg, @aes(displ, hwy, colour = cty)) + geom_point()
p
```

You can use the scale to give a palette directly:

```@example scale_colour_continuous
p + scale_colour_continuous(palette = ["#FEE0D2", "#FC9272", "#DE2D26"])
```

```@example scale_colour_continuous
p + scale_colour_continuous(palette = "plasma")
```

Binned:

```@example scale_colour_continuous
p + scale_colour_binned(palette = ["#EFEDF5", "#BCBDDC", "#756BB1"])
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_colour_continuous`](https://ggplot2.tidyverse.org/reference/scale_colour_continuous.html)
