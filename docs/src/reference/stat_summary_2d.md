# Bin and summarise in 2d (rectangle & hexagons)

`stat_summary_2d()` is a 2d variation of [`stat_summary()`](stat_summary.md). `stat_summary_hex()` is a hexagonal variation. The data are divided into bins defined by `x` and `y`, and then the values of `z` in each cell are summarised with `fun`.

## Usage

```@docs
stat_summary_2d
stat_summary_hex
```

## Examples

```@setup stat_summary_2d
using Main.ExampleData
```

```@example stat_summary_2d
d = ggplot(diamonds, @aes(carat, depth, z = price))
d + stat_summary_2d()
```

Specifying function:

```@example stat_summary_2d
d + stat_summary_2d(fun = x -> sum(x .^ 2))
```

```@example stat_summary_2d
d + stat_summary_hex()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`stat_summary_2d`](https://ggplot2.tidyverse.org/reference/stat_summary_2d.html)
