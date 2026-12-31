# Reference lines: horizontal, vertical, and diagonal

These geoms add reference lines to a plot, either horizontal, vertical, or diagonal (from a slope and an intercept). They are useful for annotating plots.

They can be used in two ways: with arguments, for lines that are the same in all facets, or with aesthetics and a data frame, for lines that differ.

## Usage

```@docs
geom_abline
geom_hline
geom_vline
```

## Examples

```@setup geom_abline
using Main.ExampleData
```

```@example geom_abline
p = ggplot(mtcars, @aes(x = wt, y = mpg)) + geom_point()
p + geom_vline(xintercept = 5)
```

```@example geom_abline
p + geom_vline(xintercept = [1, 2, 3, 4, 5])
```

```@example geom_abline
p + geom_hline(yintercept = 20)
```

Calculate the slope and intercept of the line of best fit:

```@example geom_abline
slope = cov(mtcars.wt, mtcars.mpg) / var(mtcars.wt)
p + geom_abline(intercept = mean(mtcars.mpg) - slope * mean(mtcars.wt), slope = slope)
```

But this is easier to do with `geom_smooth()`:

```@example geom_abline
p + geom_smooth(method = "lm", se = false)
```

To show different lines in different facets, use aesthetics:

```@example geom_abline
mean_wt = DataFrame(cyl = [4, 6, 8], wt = [2.28, 3.11, 4.00])
ggplot(mtcars, @aes(x = mpg, y = wt)) +
    geom_point() +
    geom_hline(@aes(yintercept = wt), data = mean_wt, inherit_aes = false) +
    facet_wrap(:cyl)
```

You can also control other aesthetics:

```@example geom_abline
ggplot(mtcars, @aes(x = mpg, y = wt)) +
    geom_point() +
    geom_hline(@aes(yintercept = wt, colour = wt), data = mean_wt, inherit_aes = false) +
    facet_wrap(:cyl)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_abline`](https://ggplot2.tidyverse.org/reference/geom_abline.html)
