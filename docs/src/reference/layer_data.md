# Information about a plot

These functions help to find out what a plot does, or to use what it calculated.

## Usage

```@docs
layer_data
get_panel_scales
last_plot
is_ggplot
```

## Examples

```@setup layer_data
using Main.ExampleData
```

```@example layer_data
p = ggplot(mpg, @aes(displ, colour = drv)) + geom_histogram(bins = 5)
layer_data(p)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`ggplot_build`](https://ggplot2.tidyverse.org/reference/ggplot_build.html), [`last_plot`](https://ggplot2.tidyverse.org/reference/last_plot.html), [`is_tests`](https://ggplot2.tidyverse.org/reference/is_tests.html)
