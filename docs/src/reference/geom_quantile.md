# Quantile regression

This fits a quantile regression to the data and draws the fitted quantiles with lines. This is a continuous analogue to `geom_boxplot()`.

## Usage

```@docs
geom_quantile
stat_quantile
```

## Examples

```@setup geom_quantile
using Main.ExampleData
```

```@example geom_quantile
m = ggplot(mpg, @aes(x = displ, y = hwy)) + geom_point()
m + geom_quantile()
```

```@example geom_quantile
m + geom_quantile(quantiles = 0.5)
```

```@example geom_quantile
m + geom_quantile(quantiles = 0.05:0.05:0.95)
```

Set aesthetics to fixed value:

```@example geom_quantile
m + geom_quantile(colour = "red", linewidth = 4, alpha = 0.5)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_quantile`](https://ggplot2.tidyverse.org/reference/geom_quantile.html)
