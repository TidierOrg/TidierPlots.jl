# Use values without scaling

Use this set of scales when your data has already been scaled, i.e. it already represents aesthetic values that ggplot2 can handle directly. These scales will not produce a legend unless you also supply the `guide` argument.

## Usage

```@docs
scale_color_identity
```

## Examples

```@setup scale_identity
using Main.ExampleData
```

```@example scale_identity
ggplot(luv_colours, @aes(u, v)) +
    geom_point(@aes(colour = col), size = 12) +
    scale_color_identity() +
    coord_fixed()
```

```@example scale_identity
df = DataFrame(x = 1:4, y = 1:4, colour = ["red", "green", "blue", "yellow"])
ggplot(df, @aes(x, y)) + geom_tile(@aes(fill = colour))
```

```@example scale_identity
ggplot(df, @aes(x, y)) + geom_tile(@aes(fill = colour)) + scale_fill_identity()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_identity`](https://ggplot2.tidyverse.org/reference/scale_identity.html)
