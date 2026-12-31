# Points

The point geom is used to create scatterplots. The scatterplot is most useful for displaying the relationship between two continuous variables. It can be used to compare one continuous and one categorical variable, or two categorical variables, but a variation like `geom_jitter()`, `geom_count()`, or `geom_bin_2d()` is usually more appropriate. A bubblechart is a scatterplot with a third variable mapped to the size of points.

## Overplotting
The biggest potential problem with a scatterplot is overplotting: whenever you have more than a few points, points may be plotted on top of one another. This can severely distort the visual appearance of the plot. There is no one solution to this problem, but there are some techniques that can help. You can add additional information with [`geom_smooth()`](geom_smooth.md), [`geom_quantile()`](geom_quantile.md) or [`geom_density_2d()`](geom_density_2d.md). If you have few unique `x` values, [`geom_boxplot()`](geom_boxplot.md) may also be useful.

Alternatively, you can summarise the number of points at each location and display that in some way, using [`geom_count()`](geom_count.md), [`geom_hex()`](geom_hex.md) or [`geom_bin_2d()`](geom_bin_2d.md).

Another technique is to make the points transparent (e.g. `geom_point(alpha = 0.05)`) or very small (e.g. `geom_point(size = 2)`).

## Usage

```@docs
geom_point
```

## Examples

```@setup geom_point
using Main.ExampleData
```

```@example geom_point
p = ggplot(mtcars, @aes(x = wt, y = mpg))
p + geom_point()
```

Add aesthetic mappings. Numbers get a continuous scale, so convert them to text for a discrete one.

```@example geom_point
cars = transform(mtcars, [:cyl, :vs, :am] .=> ByRow(string), renamecols = false)
p = ggplot(cars, @aes(x = wt, y = mpg))
p + geom_point(@aes(colour = cyl))
```

```@example geom_point
p + geom_point(@aes(shape = cyl), size = 15)
```

A "bubblechart":

```@example geom_point
p + geom_point(@aes(size = qsec)) + scale_size(range = [3, 25])
```

Set aesthetics to fixed value:

```@example geom_point
ggplot(mtcars, @aes(x = wt, y = mpg)) + geom_point(colour = "red", size = 12)
```

Varying alpha is useful for large datasets:

```@example geom_point
d = ggplot(diamonds, @aes(x = carat, y = price))
d + geom_point(alpha = 1 / 10)
```

```@example geom_point
d + geom_point(alpha = 1 / 100)
```

Points have a fill, and an outline that is set with `stroke`:

```@example geom_point
p + geom_point(fill = "white", colour = "black", size = 20, stroke = 5)
```

You can create interesting shapes by layering multiple points of different sizes:

```@example geom_point
p + geom_point(@aes(shape = cyl), colour = "black", size = 22) +
    geom_point(@aes(shape = cyl), colour = "pink", size = 14)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_point`](https://ggplot2.tidyverse.org/reference/geom_point.html)
