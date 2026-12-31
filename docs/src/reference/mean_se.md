# Summary functions

These functions summarise a vector with a value and a range. They are for use with [`stat_summary()`](stat_summary.md).

## Usage

```@docs
mean_se
mean_cl_boot
mean_cl_normal
mean_sdl
median_hilow
```

## Examples

```@setup mean_se
using Main.ExampleData
```

```@example mean_se
x = randn(100)
(mean_se(x), mean_cl_normal(x), median_hilow(x))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`mean_se`](https://ggplot2.tidyverse.org/reference/mean_se.html), [hmisc](https://ggplot2.tidyverse.org/reference/hmisc.html)
