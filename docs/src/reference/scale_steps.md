# Binned gradient colour scales

`scale_*_steps` creates a two colour binned gradient (low-high), `scale_*_steps2` creates a diverging binned colour gradient (low-mid-high), and `scale_*_stepsn` creates a n-colour binned gradient. These scales are binned variants of the [gradient scale](scale_gradient.md) family and works in the same way.

See also [`scale_color_gradient`](@ref) for the arguments.

## Examples

```@setup scale_steps
using Main.ExampleData
```

```@example scale_steps
df = DataFrame(x = rand(100), y = rand(100), z1 = randn(100))
p = ggplot(df, @aes(x, y)) + geom_point(@aes(colour = z1))
# Use scale_colour_steps for a standard binned gradient
p + scale_colour_steps()
```

Get a divergent binned scale with the *2 variant:

```@example scale_steps
p + scale_colour_steps2()
```

Define your own colour ramp to extract binned colours from:

```@example scale_steps
p + scale_colour_stepsn(colours = ["darkgreen", "yellow", "white"])
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_steps`](https://ggplot2.tidyverse.org/reference/scale_steps.html)
