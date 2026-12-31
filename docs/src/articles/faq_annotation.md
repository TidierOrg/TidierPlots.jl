# FAQ: Annotation

```@setup faq_annotation
using Main.ExampleData
```

This follows the [article of ggplot2](https://ggplot2.tidyverse.org/articles/faq-annotation.html) with the same name.

### Why does text that I add with `geom_text()` look bold or fuzzy? How can I make it more crisp?

`geom_text()` draws the text once for each row of the data, on top of each other. Use `annotate()` for a single label:

```@example faq_annotation
mean_hwy = round(mean(mpg.hwy), digits = 2)

ggplot(mpg, @aes(x = hwy)) +
    geom_histogram(binwidth = 2) +
    annotate("segment", x = mean_hwy, xend = mean_hwy, y = 0, yend = 35, color = "red") +
    annotate("text", x = mean_hwy, y = 40, label = "mean = $mean_hwy", color = "red")
```

### How can I make sure all text created with `geom_text()` fits in the bounds of the plot?

Set `vjust = "inward"` and `hjust = "inward"`.

```@example faq_annotation
df = DataFrame(x = [2, 3, 4], y = [2, 3, 4], name = ["two", "three", "four"])
ggplot(df, @aes(x, y, label = name)) + geom_text(size = 40, vjust = "inward", hjust = "inward")
```

### How can I annotate my bar plot to display counts for each bar?

Let the plot count the rows, and use the counts as text:

```@example faq_annotation
ggplot(mpg, @aes(x = drv)) +
    geom_bar() +
    stat_count(@aes(label = after_stat(count)), geom = "text", vjust = 0) +
    ylim(0, 110)
```

Or calculate them first:

```@example faq_annotation
counts = combine(groupby(mpg, :drv), nrow => :n)
ggplot(counts, @aes(x = drv, y = n)) +
    geom_col() +
    geom_text(@aes(label = n), vjust = 0) +
    ylim(0, 110)
```

### How can I annotate my stacked bar plot to display counts for each segment?

Place the text with `position_stack(vjust = 0.5)`, which is the middle of each segment.

```@example faq_annotation
segments = combine(groupby(mpg, [:class, :drv]), nrow => :n)
ggplot(segments, @aes(x = class, fill = drv, y = n)) +
    geom_col() +
    geom_text(@aes(label = n), position = position_stack(vjust = 0.5))
```

### How can I display proportions (relative frequencies) instead of counts on a bar plot?

Use the variable `prop`, which `geom_bar()` calculates:

```@example faq_annotation
ggplot(mpg, @aes(x = drv, y = after_stat(prop))) + geom_bar()
```
