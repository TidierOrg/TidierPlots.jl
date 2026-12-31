# Discretized colourbar guide

This guide is a version of [`guide_colourbar()`](guide_colourbar.md) for binned colour and fill scales. It shows areas between breaks as a single constant colour instead of the gradient known from the colourbar counterpart.

See also [`guide_colorbar`](@ref) for the arguments.

## Examples

```@setup guide_coloursteps
using Main.ExampleData
```

```@example guide_coloursteps
df = DataFrame([(X1 = a, X2 = b, value = a * b) for a in 1:10 for b in 1:10])
p = ggplot(df, @aes(X1, X2)) + geom_tile(@aes(fill = value))
# Coloursteps guide is the default for binned colour scales
p + scale_fill_binned()
```

By default each bin in the guide is the same size irrespective of how their sizes relate in data space:

```@example guide_coloursteps
p + scale_fill_binned(breaks = [10, 25, 50])
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`guide_coloursteps`](https://ggplot2.tidyverse.org/reference/guide_coloursteps.html)
