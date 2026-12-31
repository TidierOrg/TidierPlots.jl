# A quantile-quantile plot

`geom_qq()` and `stat_qq()` produce quantile-quantile plots. `geom_qq_line()` and `stat_qq_line()` compute the slope and intercept of the line connecting the points at specified quartiles of the theoretical and sample distributions.

## Usage

```@docs
geom_qq
stat_qq
stat_qq_line
```

## Examples

```@setup geom_qq
using Main.ExampleData
```

```@example geom_qq
df = DataFrame(y = randn(200))
p = ggplot(df, @aes(sample = y))
p + stat_qq() + stat_qq_line()
```

Using to explore the distribution of a variable:

```@example geom_qq
ggplot(mtcars, @aes(sample = mpg)) + stat_qq() + stat_qq_line()
```

```@example geom_qq
ggplot(mtcars, @aes(sample = mpg, colour = string(cyl))) + stat_qq() + stat_qq_line()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_qq`](https://ggplot2.tidyverse.org/reference/geom_qq.html)
