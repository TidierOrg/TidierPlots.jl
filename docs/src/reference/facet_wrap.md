# Wrap a 1d ribbon of panels into 2d

`facet_wrap()` wraps a 1d sequence of panels into 2d. This is generally a better use of screen space than `facet_grid()` because most displays are roughly rectangular.

## Usage

```@docs
facet_wrap
facet_null
```

## Examples

```@setup facet_wrap
using Main.ExampleData
```

```@example facet_wrap
p = ggplot(mpg, @aes(displ, hwy)) + geom_point()
# Use vars() to supply faceting variables:
p + facet_wrap(@vars(class))
```

Control the number of rows and columns with nrow and ncol:

```@example facet_wrap
p + facet_wrap(@vars(class), nrow = 4)
```

You can facet by multiple variables:

```@example facet_wrap
p + facet_wrap(@vars(cyl, drv))
```

Use the `labeller` option to control how labels are printed:

```@example facet_wrap
p + facet_wrap(@vars(cyl, drv), labeller = label_both)
```

To change the order in which the panels appear, change the levels of the underlying column.

```@example facet_wrap
mpg2 = transform(mpg, :class => (c -> categorical(c, levels = ["2seater", "suv", "subcompact", "pickup", "minivan", "midsize", "compact"])) => :class2)
ggplot(mpg2, @aes(displ, hwy)) + geom_point() + facet_wrap(@vars(class2))
```

By default, the same scales are used for all panels. You can allow scales to vary across the panels with the `scales` argument.

```@example facet_wrap
p + facet_wrap(@vars(class), scales = "free")
```

To repeat the same data in every panel, simply construct a data frame that does not contain the faceting variable.

```@example facet_wrap
ggplot(mpg, @aes(displ, hwy)) +
    geom_point(data = select(mpg, Not(:class)), colour = "grey85") +
    geom_point() +
    facet_wrap(@vars(class))
```

Use `strip_position` to display the facet labels at the side of your choice.

```@example facet_wrap
ggplot(economics_long, @aes(date, value)) +
    geom_line() +
    facet_wrap(@vars(variable), scales = "free_y", nrow = 2, strip_position = "top") +
    theme(strip_background = element_blank())
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`facet_wrap`](https://ggplot2.tidyverse.org/reference/facet_wrap.html), [`facet_null`](https://ggplot2.tidyverse.org/reference/facet_null.html)
