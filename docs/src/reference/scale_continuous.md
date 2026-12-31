# Position scales for continuous data (x & y)

`scale_x_continuous()` and `scale_y_continuous()` are the default scales for continuous x and y aesthetics. There are several variants that set the `transform` argument for commonly used transformations: `scale_*_log10()`, `scale_*_sqrt()` and `scale_*_reverse()`.

If you want to manipulate only labels and limits, you may wish to use [`labs()`](labs.md) and [`lims()`](lims.md).

## Usage

```@docs
scale_x_continuous
```

## Examples

```@setup scale_continuous
using Main.ExampleData
```

```@example scale_continuous
p1 = ggplot(mpg, @aes(displ, hwy)) + geom_point()
# Manipulating the default position scales lets you change the axis labels
p1 +
    scale_x_continuous("Engine displacement (L)") +
    scale_y_continuous("Highway MPG")
```

Or modify the axis limits:

```@example scale_continuous
p1 + scale_x_continuous(limits = (2, 6))
```

```@example scale_continuous
p1 + scale_x_continuous(limits = (0, 10))
```

You can also use the short hand function `xlim()`:

```@example scale_continuous
p1 + xlim(2, 6)
```

Choose where the ticks appear:

```@example scale_continuous
p1 + scale_x_continuous(breaks = [2, 4, 6])
```

Choose your own labels:

```@example scale_continuous
p1 + scale_x_continuous(breaks = [2, 4, 6], labels = ["two", "four", "six"])
```

Typically you'll pass a function to the `labels` argument:

```@example scale_continuous
df = DataFrame(x = randn(10) .* 100000, y = range(0, 1, length = 10))
p2 = ggplot(df, @aes(x, y)) + geom_point()
p2 + scale_y_continuous(labels = label_percent())
```

```@example scale_continuous
p2 + scale_x_continuous(labels = label_number(precision = 0))
```

There are also variants for the most common transformations:

```@example scale_continuous
p1 + scale_y_log10()
```

```@example scale_continuous
p1 + scale_y_sqrt()
```

```@example scale_continuous
p1 + scale_y_reverse()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_continuous`](https://ggplot2.tidyverse.org/reference/scale_continuous.html)
