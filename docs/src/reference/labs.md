# Modify axis, legend, and plot labels

Good labels are critical for making your plots accessible to a wider audience. Always ensure the axis and legend labels display the full variable name. Use the plot `title` and `subtitle` to explain the main findings. It's common to use the `caption` to provide information about the data source. `tag` can be used for adding identification tags to differentiate between multiple plots.

## Usage

```@docs
labs
get_labs
```

## Examples

```@setup labs
using Main.ExampleData
```

```@example labs
p = ggplot(mtcars, @aes(mpg, wt, colour = cyl)) + geom_point()
p + labs(colour = "Cylinders")
```

```@example labs
p + labs(x = "New x label")
```

The plot title appears above the plot, with the subtitle display in smaller text underneath it:

```@example labs
p + labs(title = "New plot title", subtitle = "A subtitle")
```

The caption appears in the bottom-right, and is often used for sources, notes or copyright:

```@example labs
p + labs(caption = "(based on data from ...)")
```

The plot tag appears at the top-left, and is typically used for labelling a subplot with a letter.

```@example labs
p + labs(title = "title", tag = "A")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [labs](https://ggplot2.tidyverse.org/reference/labs.html)
