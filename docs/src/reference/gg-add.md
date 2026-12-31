# Add components to a plot

`+` adds layers, scales, coordinate systems, facets, labels and themes to a plot. If a plot already has a setting, the last one that is added counts.

`+` between two finished plots puts them side by side. See [Arrange plots](plot_layout.md).

## Examples

```@setup gg-add
using Main.ExampleData
```

```@example gg-add
base = ggplot(mpg, @aes(x = displ, y = hwy)) + geom_point()
base + geom_smooth()
```

A vector adds several components at once. This is useful for parts that are used in more than one plot.

```@example gg-add
my_parts = [geom_smooth(method = "lm"), labs(title = "Fuel economy")]
base + my_parts
```

Adding `aes` changes the default aesthetics:

```@example gg-add
base + @aes(colour = drv)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [gg-add](https://ggplot2.tidyverse.org/reference/gg-add.html)
