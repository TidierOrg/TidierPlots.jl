# Annotation: log tick marks

This function adds log tick marks to an axis with diminishing spacing. These tick marks probably make sense only for base 10. [`guide_axis_logticks()`](guide_axis_logticks.md) does the same as part of the axis.

## Usage

```@docs
annotation_logticks
```

## Examples

```@setup annotation_logticks
using Main.ExampleData
```

```@example annotation_logticks
a = ggplot(msleep, @aes(bodywt, brainwt)) +
    geom_point() +
    scale_x_log10() +
    scale_y_log10() +
    theme_bw()
a
```

Default: log ticks on bottom and left:

```@example annotation_logticks
a + annotation_logticks()
```

Log ticks for y, on left and right:

```@example annotation_logticks
a + annotation_logticks(sides = "lr")
```

All four sides, without the minor grid lines:

```@example annotation_logticks
a + annotation_logticks(sides = "trbl") + theme(panel_grid_minor = element_blank())
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`annotation_logticks`](https://ggplot2.tidyverse.org/reference/annotation_logticks.html)
