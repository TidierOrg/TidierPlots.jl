# Discrete colour scales

The default discrete colour scale. In TidierPlots, its colours can be told apart with colour blindness. If there are more than seven categories, it uses evenly spaced hues like [`scale_colour_hue()`](scale_hue.md).

## Usage

```@docs
scale_color_discrete
```

## Examples

```@setup scale_colour_discrete
using Main.ExampleData
```

```@example scale_colour_discrete
p = ggplot(mpg, @aes(displ, hwy, colour = drv)) + geom_point()
p
```

You can use the scale to give a palette directly:

```@example scale_colour_discrete
p + scale_colour_discrete(palette = "Dark2_3")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_colour_discrete`](https://ggplot2.tidyverse.org/reference/scale_colour_discrete.html)
