# Evenly spaced colours for discrete data

Maps each level to an evenly spaced hue on the colour wheel. It does not generate colour-blind safe palettes. This is the default of ggplot2.

See also [`scale_color_hue`](@ref) for the arguments.

## Examples

```@setup scale_hue
using Main.ExampleData
```

```@example scale_hue
dsamp = diamonds[1:54:end, :]
d = ggplot(dsamp, @aes(carat, price)) + geom_point(@aes(colour = clarity))
d + scale_colour_hue()
```

Adjust luminosity and chroma:

```@example scale_hue
d + scale_colour_hue(l = 40, c = 30)
```

```@example scale_hue
d + scale_colour_hue(l = 70, c = 150)
```

Change range of hues used:

```@example scale_hue
d + scale_colour_hue(h = (0, 90))
```

```@example scale_hue
d + scale_colour_hue(h = (180, 270))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_hue`](https://ggplot2.tidyverse.org/reference/scale_hue.html)
