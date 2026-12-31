# Create an annotation layer

This function adds geoms to a plot, but unlike a typical geom function, the properties of the geoms are not mapped from variables of a data frame, but are instead passed in as vectors. This is useful for adding small annotations (such as text labels).

## Usage

```@docs
annotate
```

## Examples

```@setup annotate
using Main.ExampleData
```

```@example annotate
p = ggplot(mtcars, @aes(x = wt, y = mpg)) + geom_point()
p + annotate("text", x = 4, y = 25, label = "Some text")
```

```@example annotate
p + annotate("text", x = 2:5, y = 25, label = "Some text")
```

```@example annotate
p + annotate("rect", xmin = 3, xmax = 4.2, ymin = 12, ymax = 21, alpha = 0.2)
```

```@example annotate
p + annotate("segment", x = 2.5, xend = 4, y = 15, yend = 25, colour = "blue")
```

```@example annotate
p + annotate("pointrange", x = 3.5, y = 20, ymin = 12, ymax = 28, colour = "red", size = 15, linewidth = 3)
```

```@example annotate
p + annotate("text", x = 2:3, y = 20:21, label = ["my label", "label 2"])
```

With `parse = true`, labels are LaTeX instead of the expressions of R:

```@example annotate
p + annotate("text", x = 4, y = 25, label = "R^2 = 0.75", parse = true)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [annotate](https://ggplot2.tidyverse.org/reference/annotate.html)
