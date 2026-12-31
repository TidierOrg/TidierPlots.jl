# Gradient colour scales

`scale_*_gradient` creates a two colour gradient (low-high), `scale_*_gradient2` creates a diverging colour gradient (low-mid-high), `scale_*_gradientn` creates a n-colour gradient.

## Usage

```@docs
scale_color_gradient
```

## Examples

```@setup scale_gradient
using Main.ExampleData
```

```@example scale_gradient
df = DataFrame(x = rand(100), y = rand(100), z1 = randn(100))
df.z2 = abs.(df.z1)
p = ggplot(df, @aes(x, y))
p + geom_point(@aes(colour = z2)) + scale_colour_gradient()
```

For diverging colour scales use gradient2:

```@example scale_gradient
p + geom_point(@aes(colour = z1)) + scale_colour_gradient2()
```

Use your own colour scale with gradientn:

```@example scale_gradient
p + geom_point(@aes(colour = z1)) + scale_colour_gradientn(colours = ["darkgreen", "yellow", "white"])
```

Equivalent fill scales do the same job for the fill aesthetic:

```@example scale_gradient
ggplot(faithfuld, @aes(waiting, eruptions)) +
    geom_raster(@aes(fill = density)) +
    scale_fill_gradientn(colours = ["darkgreen", "yellow", "white"])
```

Adjust colour choices with low and high:

```@example scale_gradient
p + geom_point(@aes(colour = z2)) + scale_colour_gradient(low = "white", high = "black")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_gradient`](https://ggplot2.tidyverse.org/reference/scale_gradient.html)
