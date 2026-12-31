# Compute empirical cumulative distribution

The empirical cumulative distribution function (ECDF) provides an alternative visualisation of distribution. Compared to other visualisations that rely on density (like [`geom_histogram()`](geom_histogram.md)), the ECDF doesn't require any tuning parameters and handles both continuous and discrete variables.

## Usage

```@docs
geom_ecdf
stat_ecdf
```

## Examples

```@setup stat_ecdf
using Main.ExampleData
```

```@example stat_ecdf
df = DataFrame(x = [randn(100) .* 3; randn(100) .* 10], g = repeat(["a", "b"], inner = 100))
ggplot(df, @aes(x)) + stat_ecdf(geom = "step")
```

Don't go to positive/negative infinity:

```@example stat_ecdf
ggplot(df, @aes(x)) + stat_ecdf(geom = "step", pad = false)
```

Multiple ECDFs:

```@example stat_ecdf
ggplot(df, @aes(x, colour = g)) + stat_ecdf()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`stat_ecdf`](https://ggplot2.tidyverse.org/reference/stat_ecdf.html)
