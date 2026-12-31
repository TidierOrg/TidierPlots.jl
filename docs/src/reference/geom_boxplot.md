# A box and whiskers plot (in the style of Tukey)

The boxplot compactly displays the distribution of a continuous variable. It visualises five summary statistics (the median, two hinges and two whiskers), and all "outlying" points individually.

## Usage

```@docs
geom_boxplot
stat_boxplot
```

## Examples

```@setup geom_boxplot
using Main.ExampleData
```

```@example geom_boxplot
p = ggplot(mpg, @aes(class, hwy))
p + geom_boxplot()
```

Orientation follows the discrete axis:

```@example geom_boxplot
ggplot(mpg, @aes(hwy, class)) + geom_boxplot()
```

```@example geom_boxplot
p + geom_boxplot(notch = true)
```

```@example geom_boxplot
p + geom_boxplot(varwidth = true)
```

```@example geom_boxplot
p + geom_boxplot(fill = "white", colour = "#3366FF")
```

By default, outlier points match the colour of the box. Use `outlier_colour` to override:

```@example geom_boxplot
p + geom_boxplot(outlier_colour = "red", outlier_shape = 1)
```

Remove outliers when overlaying boxplot with original data points:

```@example geom_boxplot
p + geom_boxplot(outlier_shape = nothing) + geom_jitter(width = 0.2)
```

Boxplots are automatically dodged when any aesthetic is a factor:

```@example geom_boxplot
p + geom_boxplot(@aes(colour = drv))
```

You can also use boxplots with continuous x, as long as you supply a grouping variable. `cut_width()` is particularly useful:

```@example geom_boxplot
ggplot(diamonds, @aes(carat, price)) + geom_boxplot(@aes(group = cut_width(carat, 0.25)), outlier_alpha = 0.1)
```

It's possible to draw a boxplot with your own computations if you use stat = "identity":

```@example geom_boxplot
df = DataFrame(x = string.(1:2), y0 = [-1.1, -0.9], y25 = [-0.4, -0.2], y50 = [0.1, 0.4], y75 = [0.7, 0.8], y100 = [2.1, 1.7])
ggplot(df, @aes(x)) +
    geom_boxplot(@aes(ymin = y0, lower = y25, middle = y50, upper = y75, ymax = y100), stat = "identity")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_boxplot`](https://ggplot2.tidyverse.org/reference/geom_boxplot.html)
