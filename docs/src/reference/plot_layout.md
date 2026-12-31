# Arrange plots

In R, the patchwork package combines several plots into one. In TidierPlots, this is built in.

- `p1 + p2` or `p1 | p2`: next to each other
- `p1 / p2`: on top of each other
- `p1 + p2 + p3 + plot_layout(...)`: in a grid

## Usage

```@docs
plot_layout
```

## Examples

```@setup plot_layout
using Main.ExampleData
```

```@example plot_layout
p1 = ggplot(mtcars) + geom_point(@aes(mpg, disp))
p2 = ggplot(mtcars) + geom_boxplot(@aes(gear, disp, group = gear))
p3 = ggplot(mtcars) + geom_smooth(@aes(disp, qsec))
p4 = ggplot(mtcars) + geom_bar(@aes(carb))
p1 + p2
```

```@example plot_layout
p1 / p2
```

```@example plot_layout
(p1 | p2 | p3) / p4
```

```@example plot_layout
p1 + p2 + p3 + p4 + plot_layout(ncol = 2, widths = [2, 1])
```

The data in these examples is described in [Example data](data.md).
