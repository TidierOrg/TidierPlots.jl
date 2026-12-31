# Position scales for discrete data

`scale_x_discrete()` and `scale_y_discrete()` are used to set the values for discrete x and y scale aesthetics. For simple manipulation of scale labels and limits, you may wish to use [`labs()`](labs.md) and [`lims()`](lims.md) instead.

## Usage

```@docs
scale_x_discrete
```

## Examples

```@setup scale_discrete
using Main.ExampleData
```

```@example scale_discrete
ggplot(diamonds, @aes(cut)) + geom_bar()
```

The discrete position scale is added automatically whenever you have a discrete position.

```@example scale_discrete
d = ggplot(subset(diamonds, :carat => ByRow(>(1.5))), @aes(cut, clarity)) + geom_jitter()
d + scale_x_discrete("Cut")
```

```@example scale_discrete
d + scale_x_discrete("Cut", labels = Dict("Fair" => "F", "Good" => "G", "Very Good" => "VG", "Premium" => "P", "Ideal" => "I"))
```

Use limits to adjust which levels (and in what order) are displayed:

```@example scale_discrete
d + scale_x_discrete(limits = ["Fair", "Ideal"])
```

You can also use the short hand functions xlim and ylim:

```@example scale_discrete
d + xlim("Fair", "Ideal", "Good")
```

Put the categories in the order of another variable:

```@example scale_discrete
means = sort(combine(groupby(mpg, :manufacturer), :cty => mean => :cty), :cty)
ggplot(mpg, @aes(manufacturer, cty)) +
    geom_point() +
    scale_x_discrete(limits = means.manufacturer, guide = guide_axis(angle = 45))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_discrete`](https://ggplot2.tidyverse.org/reference/scale_discrete.html)
