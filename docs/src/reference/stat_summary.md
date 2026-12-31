# Summarise y values at unique/binned x

`stat_summary()` operates on unique `x` or `y`; `stat_summary_bin()` operates on binned `x` or `y`. They are more flexible versions of [`stat_bin()`](geom_histogram.md): instead of just counting, they can compute any aggregate.

## Usage

```@docs
stat_summary
stat_summary_bin
```

## Examples

```@setup stat_summary
using Main.ExampleData
```

```@example stat_summary
d = ggplot(mtcars, @aes(cyl, mpg)) + geom_point()
d + stat_summary(fun_data = mean_cl_boot, colour = "red", linewidth = 3, size = 15)
```

You can supply individual functions to summarise the value at each x:

```@example stat_summary
d + stat_summary(fun = median, colour = "red", size = 15, geom = "point")
```

```@example stat_summary
d + stat_summary(fun = mean, colour = "red", geom = "line")
```

```@example stat_summary
d + stat_summary(fun = mean, fun_min = minimum, fun_max = maximum, colour = "red")
```

With bars, and errors:

```@example stat_summary
ggplot(mpg, @aes(class, hwy)) +
    stat_summary(fun = mean, geom = "col", fill = "grey70") +
    stat_summary(fun_data = mean_se, geom = "errorbar", width = 0.3)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`stat_summary`](https://ggplot2.tidyverse.org/reference/stat_summary.html)
