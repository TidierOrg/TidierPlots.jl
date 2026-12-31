# Simultaneously dodge and jitter

This is primarily used for aligning points generated through `geom_point()` with dodged boxplots (e.g., a `geom_boxplot()` with a fill aesthetic supplied).

## Usage

```@docs
position_jitterdodge
```

## Examples

```@setup position_jitterdodge
using Main.ExampleData
```

```@example position_jitterdodge
dsub = diamonds[1:54:end, :]
ggplot(dsub, @aes(x = cut, y = carat, fill = clarity)) +
    geom_boxplot(outlier_shape = nothing) +
    geom_point(shape = 21, size = 5, position = position_jitterdodge())
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`position_jitterdodge`](https://ggplot2.tidyverse.org/reference/position_jitterdodge.html)
