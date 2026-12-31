# FAQ: Axes

```@setup faq_axes
using Main.ExampleData
```

This follows the [article of ggplot2](https://ggplot2.tidyverse.org/articles/faq-axes.html) with the same name.

## Label placement

### How can I rotate the axis tick labels so that long labels don't overlap?

Set the `angle` of the text in `theme()`. In the following plot, the labels of the x axis overlap:

```@example faq_axes
p = ggplot(msleep, @aes(x = order, y = sleep_total)) + geom_boxplot()
p
```

*Rotate the labels.* The angle can be anything between 0 and 360 degrees.

```@example faq_axes
p + theme(axis_text_x = element_text(angle = 90, vjust = 0.5, hjust = 1))
```

*Flip the axes.* There is more room for long labels on the y axis.

```@example faq_axes
ggplot(msleep, @aes(y = order, x = sleep_total)) + geom_boxplot()
```

*Dodge the labels.* [`guide_axis`](@ref) places them in several rows.

```@example faq_axes
p + scale_x_discrete(guide = guide_axis(n_dodge = 3))
```

*Omit labels that overlap.* This is better for variables with an obvious order, so that it is easy to guess what is missing.

```@example faq_axes
p + scale_x_discrete(guide = guide_axis(check_overlap = true))
```

### How can I remove axis labels?

Set the parts of the theme to `element_blank()`. `axis_title` is the name of the variable, and `axis_text` is the text at the ticks.

```@example faq_axes
p + theme(
    axis_title_x = element_blank(),
    axis_text_x = element_blank(),
    axis_ticks_x = element_blank())
```

`theme_void()` removes everything except for the data.

```@example faq_axes
p + theme_void()
```

### How can I add multi-row axis labels with a grouping variable?

Use facets without space between them, with the labels of the facets below the axis.

```@example faq_axes
sales = DataFrame(
    value = [10, 15, 15, 20, 10, 25, 30, 30],
    quarter = repeat(["Q1", "Q2", "Q3", "Q4"], 2),
    year = repeat([2020, 2021], inner = 4))

ggplot(sales, @aes(x = quarter, y = value)) +
    geom_col() +
    facet_wrap(:year, strip_position = "bottom") +
    theme(
        panel_spacing = 0,
        strip_background = element_blank()) +
    labs(x = nothing)
```

## Label formatting and customization

### How can I customize the text shown on the axis labels?

Use the `labels` argument of the scale. The labels can be in the same order as the categories, which starts at the bottom of a y axis:

```@example faq_axes
ggplot(mpg, @aes(y = drv)) +
    geom_bar() +
    scale_y_discrete(labels = ["Four wheel drive", "Front wheel drive", "Rear wheel drive"])
```

With a `Dict`, you do not have to worry about the order:

```@example faq_axes
ggplot(mpg, @aes(y = drv)) +
    geom_bar() +
    scale_y_discrete(labels = Dict(
        "f" => "Front wheel drive",
        "r" => "Rear wheel drive",
        "4" => "Four wheel drive"))
```

### How can I stop TidierPlots from using scientific notation on axis labels?

Use one of the [label functions](../reference/label_number.md), such as `label_number()` or `label_comma()`.

```@example faq_axes
ggplot(txhousing, @aes(x = median, y = volume)) +
    geom_point(na_rm = true) +
    scale_x_continuous(labels = label_number()) +
    scale_y_continuous(labels = label_comma())
```

### How can I change the number of decimal places on axis labels?

Set the `accuracy` in `label_number()`: 0.1 shows 1 decimal place, and 0.0001 shows 4.

```@example faq_axes
ggplot(seals, @aes(x = delta_long, y = delta_lat)) +
    geom_point() +
    scale_x_continuous(labels = label_number(accuracy = 0.1)) +
    scale_y_continuous(labels = label_number(accuracy = 0.0001))
```

### How can I add percentage symbols (%) to axis labels?

Use `label_percent()`. It multiplies values by 100, unless you change the `scale`.

```@example faq_axes
ggplot(economics, @aes(x = date, y = psavert)) +
    geom_line() +
    scale_y_continuous(labels = label_percent(scale = 1, accuracy = 1))
```

### How can I add superscripts and subscripts to axis labels?

Titles can be anything that Makie draws as text, such as `rich` text or a string from LaTeXStrings.jl.

```@example faq_axes
using Makie: rich, superscript, subscript

ggplot(mpg, @aes(x = cty^2, y = log10(hwy))) +
    geom_point() +
    labs(x = rich("cty", superscript("2")), y = rich("log", subscript("10"), "(hwy)"))
```

## Custom breaks

### How can I increase or decrease the number of axis ticks?

Use the `breaks` and `minor_breaks` of the scale. `nothing` removes them. There are grid lines at all breaks, so this is also how to change the number of grid lines.

```@example faq_axes
ggplot(mpg, @aes(x = cty, y = hwy)) +
    geom_point() +
    scale_x_continuous(breaks = 9:3:35, minor_breaks = 8.5:1:35.5) +
    scale_y_continuous(breaks = [12, 23, 36, 41], minor_breaks = nothing)
```

### How can I remove the space between the plot and the axis?

Set `expand = expansion()` in the scales. To remove it on all sides:

```@example faq_axes
ggplot(faithfuld, @aes(waiting, eruptions)) +
    geom_raster(@aes(fill = density)) +
    scale_x_continuous(expand = expansion()) +
    scale_y_continuous(expand = expansion())
```

[`expansion`](@ref) can also be different at the lower and the upper end. This removes the space below the bars, and keeps some above them:

```@example faq_axes
ggplot(mpg, @aes(drv)) +
    geom_bar() +
    scale_y_continuous(expand = expansion(mult = (0, 0.05)))
```
