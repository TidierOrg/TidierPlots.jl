# Horizontal error bars

Error bars along the x axis. `geom_errorbar()` with `y`, `xmin` and `xmax` does the same.

## Usage

```@docs
geom_errorbarh
```

## Examples

```@setup geom_errorbarh
using Main.ExampleData
```

```@example geom_errorbarh
df = DataFrame(trt = ["1", "1", "2", "2"], group = ["1", "2", "1", "2"], upper = [1.1, 5.3, 3.3, 4.2], lower = [0.8, 4.6, 2.4, 3.6])
ggplot(df) + geom_errorbarh(@aes(y = trt, xmin = lower, xmax = upper, colour = group), width = 0.2)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_linerange`](https://ggplot2.tidyverse.org/reference/geom_linerange.html)
