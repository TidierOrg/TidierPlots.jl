# Sequential, diverging and qualitative colour scales from ColorBrewer

The `brewer` scales provide sequential, diverging and qualitative colour schemes from ColorBrewer. These are particularly well suited to display discrete values on a map. See [colorbrewer2.org](https://colorbrewer2.org) for more information. The `distiller` scales extend brewer scales by smoothly interpolating colours from any palette to a continuous scale. The `fermenter` scales provide binned versions of the brewer scales.

## Usage

```@docs
scale_color_brewer
```

## Examples

```@setup scale_brewer
using Main.ExampleData
```

```@example scale_brewer
dsamp = diamonds[1:54:end, :]
d = ggplot(dsamp, @aes(carat, price)) + geom_point(@aes(colour = clarity))
d + scale_colour_brewer()
```

Change scale label:

```@example scale_brewer
d + scale_colour_brewer("Diamond\nclarity")
```

Select brewer palette to use:

```@example scale_brewer
d + scale_colour_brewer(palette = "Greens")
```

```@example scale_brewer
d + scale_colour_brewer(palette = "Set1")
```

`scale_fill_brewer` works just the same as `scale_colour_brewer` but for fill colours:

```@example scale_brewer
p = ggplot(diamonds, @aes(x = price, fill = cut)) + geom_histogram(position = "dodge", binwidth = 1000)
p + scale_fill_brewer()
```

The order of colour can be reversed:

```@example scale_brewer
p + scale_fill_brewer(direction = -1)
```

Use distiller variant with continuous data:

```@example scale_brewer
v = ggplot(faithfuld) + geom_raster(@aes(waiting, eruptions, fill = density))
v + scale_fill_distiller()
```

```@example scale_brewer
v + scale_fill_distiller(palette = "Spectral")
```

Or use blender variants to discretize continuous data:

```@example scale_brewer
v + scale_fill_fermenter()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_brewer`](https://ggplot2.tidyverse.org/reference/scale_brewer.html)
