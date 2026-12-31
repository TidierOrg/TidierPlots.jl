# Vertical intervals: lines, crossbars & errorbars

Various ways of representing a vertical interval defined by `x`, `ymin` and `ymax`. Each case draws a single graphical object.

## Usage

```@docs
geom_linerange
geom_pointrange
geom_errorbar
geom_crossbar
```

## Examples

```@setup geom_linerange
using Main.ExampleData
```

Create a simple example dataset:

```@example geom_linerange
df = DataFrame(
    trt = ["1", "1", "2", "2"],
    resp = [1, 5, 3, 4],
    group = ["1", "2", "1", "2"],
    upper = [1.1, 5.3, 3.3, 4.2],
    lower = [0.8, 4.6, 2.4, 3.6]
)
p = ggplot(df, @aes(x = trt, y = resp, colour = group))
p + geom_linerange(@aes(ymin = lower, ymax = upper))
```

```@example geom_linerange
p + geom_pointrange(@aes(ymin = lower, ymax = upper))
```

```@example geom_linerange
p + geom_errorbar(@aes(ymin = lower, ymax = upper), width = 0.2)
```

If you want to dodge bars and error bars, give both the same width:

```@example geom_linerange
p2 = ggplot(df, @aes(x = trt, y = resp, fill = group))
dodge = position_dodge(width = 0.9)
p2 + geom_col(position = dodge) +
    geom_errorbar(@aes(ymin = lower, ymax = upper, group = group), position = dodge, width = 0.25)
```

```@example geom_linerange
p2 + geom_crossbar(@aes(ymin = lower, ymax = upper), width = 0.2)
```

Horizontal error bars:

```@example geom_linerange
ggplot(df) + geom_errorbarh(@aes(y = trt, xmin = lower, xmax = upper, colour = group), width = 0.2)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_linerange`](https://ggplot2.tidyverse.org/reference/geom_linerange.html)
