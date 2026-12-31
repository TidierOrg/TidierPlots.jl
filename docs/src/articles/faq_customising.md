# FAQ: Customising

```@setup faq_customising
using Main.ExampleData
```

This follows the [article of ggplot2](https://ggplot2.tidyverse.org/articles/faq-customising.html) with the same name.

```@example faq_customising
p = ggplot(mpg, @aes(x = hwy, y = cty, color = drv)) + geom_point()
p
```

## Legends

### How can I change the legend title?

Use `labs()` with the name of the aesthetic:

```@example faq_customising
p + labs(color = "Drive train")
```

If a legend is for more than one aesthetic, change the title of all of them:

```@example faq_customising
ggplot(mpg, @aes(x = hwy, y = cty, color = drv, shape = drv)) +
    geom_point() +
    labs(color = "Drive train", shape = "Drive train")
```

### How can I increase the spacing between legend keys?

Make the keys larger, and remove their background:

```@example faq_customising
p + theme(legend_key_size = 40, legend_key = element_rect(color = nothing, fill = nothing))
```

### How can I change the key labels in the legend?

Use the `labels` of the scale:

```@example faq_customising
p + scale_color_discrete(labels = Dict(
    "4" => "4-wheel drive", "f" => "Front-wheel drive", "r" => "Rear-wheel drive"))
```

### How can I change the font sizes in the legend?

Use `legend_text` for the labels, and `legend_title`. Sizes are in pixels.

```@example faq_customising
p + theme(
    legend_text = element_text(size = 20, color = "red"),
    legend_title = element_text(size = 14, face = "bold.italic"))
```

## Colours

### How can I change the background colour of a plot?

`panel_background` is behind the data, and `plot_background` is the rest.

```@example faq_customising
ggplot(mpg, @aes(x = hwy, y = cty)) +
    geom_point() +
    theme(
        panel_background = element_rect(fill = "lightblue"),
        plot_background = element_rect(fill = "grey90"))
```

A [complete theme](../reference/ggtheme.md) might already do what you want:

```@example faq_customising
ggplot(mpg, @aes(x = hwy, y = cty)) + geom_point() + theme_minimal()
```

### How can I change the colour of missing values?

They are grey, unless the scale has another `na_value`.

```@example faq_customising
df = DataFrame(group = ["1", "1", "2", "2", "2", "2"], outcome = ["yes", "no", "yes", "no", "no", missing])
ggplot(df, @aes(x = group, fill = outcome)) + geom_bar()
```

```@example faq_customising
ggplot(df, @aes(x = group, fill = outcome)) +
    geom_bar() +
    scale_fill_discrete(na_value = "purple")
```

## Fonts

### How can I change the default font size?

Complete themes have a `base_size`:

```@example faq_customising
p + theme_grey(base_size = 22)
```

To use it for all plots that follow, call `theme_set(theme_grey(base_size = 22))`.

### How can I change the font size of the plot title and subtitle?

```@example faq_customising
p + labs(title = "This is the plot title", subtitle = "And this is the subtitle") +
    theme(
        plot_title = element_text(size = 28, color = "red"),
        plot_subtitle = element_text(size = 20, face = "bold.italic"))
```

### How can I change the font size of axis labels?

`axis_title` is for the titles, and `axis_text` for the text at the ticks. Both have variants for one axis, such as `axis_title_x`.

```@example faq_customising
p + labs(x = "This is HUGE", y = "This is tiny") +
    theme(
        axis_title_x = element_text(size = 30, color = "red"),
        axis_title_y = element_text(size = 10, face = "bold.italic"),
        axis_text = element_text(size = 18, color = "blue"))
```

### How can I change the font size of `geom_text()`?

Use the `size` argument, which is in pixels like all other sizes:

```@example faq_customising
df = DataFrame(x = [2, 3, 4], y = [2, 3, 4], name = ["two", "three", "four"])
ggplot(df, @aes(x, y, label = name)) + geom_text(size = 30) + xlim(1.8, 4.2)
```

Or map it to a variable:

```@example faq_customising
ggplot(df, @aes(x, y, label = name)) + geom_text(@aes(size = 8 * x)) + scale_size_identity() + xlim(1.8, 4.2)
```
