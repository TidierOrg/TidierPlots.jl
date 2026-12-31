# Explicitly draw plot

Generally, you do not need to print or plot a ggplot2 plot explicitly: plots are displayed when they are created. Use `TidierPlots_set("plot_show", false)` to stop this, for example in notebooks, which show the last value themselves.

`draw_ggplot()` returns a Makie figure, which can be changed further.

## Usage

```@docs
draw_ggplot
TidierPlots_set
```

## Examples

```@setup print.ggplot
using Main.ExampleData
```

```@example print.ggplot
p = ggplot(mpg, @aes(displ, hwy)) + geom_point()
fig = draw_ggplot(p, (500, 300))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [print.ggplot](https://ggplot2.tidyverse.org/reference/print.ggplot.html)
