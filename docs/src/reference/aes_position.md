# Position related aesthetics: x, y, xmin, xmax, ymin, ymax, xend, yend

The following aesthetics can be used to specify the position of elements: `x`, `y`, `xmin`, `xmax`, `ymin`, `ymax`, `xend`, `yend`.

`x` and `y` define the locations of points or of positions along a line or path. `x`, `y` and `xend`, `yend` define the starting and ending points of segment and curve geometries. `xmin`, `xmax`, `ymin` and `ymax` can be used to specify the position of annotations and to represent rectangular areas.

## Examples

```@setup aes_position
using Main.ExampleData
```

```@example aes_position
cuts = combine(groupby(diamonds, :cut), :price => mean => :fit, :price => (v -> std(v) / sqrt(length(v))) => :se)
ggplot(cuts, @aes(x = cut, y = fit, ymin = fit - se, ymax = fit + se, colour = cut)) +
    geom_pointrange()
```

```@example aes_position
p = ggplot(mtcars, @aes(x = wt, y = mpg)) + geom_point()
p + annotate("rect", xmin = 2, xmax = 3.5, ymin = 2, ymax = 25, fill = "darkgrey", alpha = 0.5)
```

```@example aes_position
p + annotate("segment", x = 5, y = 30, xend = 3.5, yend = 25, arrow = arrow())
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`aes_position`](https://ggplot2.tidyverse.org/reference/aes_position.html)
