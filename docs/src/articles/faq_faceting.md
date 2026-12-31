# FAQ: Faceting

```@setup faq_faceting
using Main.ExampleData
```

This follows the [article of ggplot2](https://ggplot2.tidyverse.org/articles/faq-faceting.html) with the same name.

## Panes

### What is the difference between `facet_wrap()` and `facet_grid()`?

Use `facet_wrap()` for one variable, and `facet_grid()` for a grid with two variables.

```@example faq_faceting
ggplot(mpg, @aes(x = cty)) + geom_histogram() + facet_wrap(:drv)
```

```@example faq_faceting
ggplot(mpg, @aes(x = cty)) + geom_histogram() + facet_grid(rows = :cyl, cols = :drv)
```

Some of these panes are empty, because no car has this combination of values. With two variables, `facet_wrap()` only has panes for the combinations that exist:

```@example faq_faceting
ggplot(mpg, @aes(x = cty)) + geom_histogram() + facet_wrap(vars(:cyl, :drv))
```

`facet_wrap()` has arguments for the number of rows and columns, `nrow` and `ncol`. `facet_grid()` can also use one variable, for rows or for columns:

```@example faq_faceting
ggplot(mpg, @aes(x = cty)) + geom_histogram() + facet_grid(rows = :cyl)
```

### How can I place a vertical line (`geom_vline()`) in each pane of a faceted plot?

Calculate the positions first. The data of the lines needs the variable of the facets.

```@example faq_faceting
mpg_summary = combine(groupby(mpg, :drv), :hwy => mean => :hwy_mean)

ggplot(mpg, @aes(x = hwy)) +
    geom_histogram(binwidth = 5) +
    facet_wrap(:drv) +
    geom_vline(mpg_summary, @aes(xintercept = hwy_mean), colour = "red")
```

## Axes

### How can I set individual axis limits for facets?

Use `scales = "free"`, `"free_x"` or `"free_y"`:

```@example faq_faceting
p = ggplot(mpg, @aes(x = cty, y = hwy)) + geom_point()
p + facet_grid(rows = :cyl, cols = :drv, scales = "free")
```

If each pane should include some values, add `expand_limits()`:

```@example faq_faceting
p + facet_grid(rows = :cyl, cols = :drv, scales = "free") + expand_limits(x = 10, y = [20, 25])
```

## Facet labels

### How can I remove the facet labels entirely?

Set `strip_text` to `element_blank()`, or `strip_text_x` and `strip_text_y` for only one of the directions.

```@example faq_faceting
p + facet_grid(rows = :cyl, cols = :drv) + theme(strip_text = element_blank())
```

### The facet labels in my plot are too long. How can I wrap them?

Use [`label_wrap_gen`](@ref) with the largest number of characters in a line.

```@example faq_faceting
df = DataFrame(x = randn(100), group = repeat(["A long group name for the first group",
    "A muuuuuuuuuuuuuch longer group name for the second group"], inner = 50))

ggplot(df, @aes(x = x)) +
    geom_histogram(binwidth = 0.5) +
    facet_wrap(:group, labeller = labeller(group = label_wrap_gen(25)))
```

### How can I set different axis labels for facets?

Place the labels of the facets where the titles of the axes would be, and give them other names with a labeller. This is useful for data with different scales.

```@example faq_faceting
df = DataFrame(
    year = repeat(2016:2021, 2),
    price = [10, 10, 13, 12, 14, 15, 1000, 1010, 1200, 1050, 1105, 1300],
    country = repeat(["US", "Japan"], inner = 6))

ggplot(df, @aes(x = year, y = price)) +
    geom_line() +
    facet_wrap(:country, ncol = 1, scales = "free_y", strip_position = "left",
        labeller = as_labeller(Dict("US" => "US Dollars (USD)", "Japan" => "Japanese Yens (JPY)"))) +
    labs(y = nothing) +
    theme(strip_background = element_blank())
```
