# Scale for line patterns

Default line types based on a set supplied by Richard Pearson, University of Manchester.

## Usage

```@docs
scale_linetype
```

## Examples

```@setup scale_linetype
using Main.ExampleData
```

```@example scale_linetype
base = ggplot(economics_long, @aes(date, value01))
base + geom_line(@aes(group = variable))
```

```@example scale_linetype
base + geom_line(@aes(linetype = variable))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_linetype`](https://ggplot2.tidyverse.org/reference/scale_linetype.html)
