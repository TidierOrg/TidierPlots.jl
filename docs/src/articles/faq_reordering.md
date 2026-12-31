# FAQ: Reordering

```@setup faq_reordering
using Main.ExampleData
```

This follows the [article of ggplot2](https://ggplot2.tidyverse.org/articles/faq-reordering.html) with the same name.

The order of categories is the order of the levels of a `CategoricalArray`, or alphabetical for text. CategoricalArrays.jl does for Julia what factors do for R.

## Bar plots

### How can I reorder the bars in a bar plot by their value?

Change the order of the levels, or give the order to the scale.

```@example faq_reordering
counts = sort(combine(groupby(mpg, :class), nrow => :n), :n)

ggplot(mpg, @aes(y = class)) +
    geom_bar() +
    scale_y_discrete(limits = counts.class)
```

The same with the levels of the column:

```@example faq_reordering
cars = copy(mpg)
cars.class = categorical(cars.class, levels = reverse(counts.class))
ggplot(cars, @aes(y = class)) + geom_bar()
```

### How can I reorder the stacks in a stacked bar plot?

Change the levels of the variable that `fill` is mapped to. The legend has the same order.

```@example faq_reordering
reversed = copy(diamonds)
reversed.clarity = categorical(string.(reversed.clarity), levels = reverse(levels(diamonds.clarity)))
ggplot(reversed, @aes(x = cut, fill = clarity)) + geom_bar()
```

To keep the order in the legend, use `position_stack(reverse = true)` instead.

## Box plots

### How can I control the order of boxes in a side-by-side box plot?

This is an order by the median of each group:

```@example faq_reordering
medians = sort(combine(groupby(mpg, :class), :hwy => median => :hwy), :hwy)

ggplot(mpg, @aes(x = class, y = hwy)) +
    geom_boxplot() +
    scale_x_discrete(limits = medians.class)
```

## Facets

### How can I control the order of panes created with `facet_wrap()` or `facet_grid()`?

Change the levels of the variable.

```@example faq_reordering
cars.drv = categorical(cars.drv, levels = ["r", "f", "4"])
ggplot(cars, @aes(x = displ, y = hwy)) + geom_point() + facet_wrap(:drv)
```

## Overplotting

### How can I control the order of the points plotted?

Points are drawn in the order of the rows, so sorting the data changes which ones are on top. To be sure that some points are above all others, draw them in their own layer:

```@example faq_reordering
subcompact = mpg[mpg.class .== "subcompact", :]
ggplot(mpg, @aes(x = displ, y = hwy)) +
    geom_point(size = 25, colour = "grey70") +
    geom_point(subcompact, size = 25, colour = "red")
```
