# Axis with logarithmic tick marks

This axis guide replaces the placement of ticks marks at intervals in log10 space.

See also [`guide_axis`](@ref) for the arguments.

## Examples

```@setup guide_axis_logticks
using Main.ExampleData
```

```@example guide_axis_logticks
ggplot(msleep, @aes(bodywt, brainwt)) +
    geom_point() +
    scale_x_log10(guide = guide_axis_logticks()) +
    scale_y_log10(guide = guide_axis_logticks())
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`guide_axis_logticks`](https://ggplot2.tidyverse.org/reference/guide_axis_logticks.html)
