# Smoothed density estimates

Computes and draws kernel density estimate, which is a smoothed version of the histogram. This is a useful alternative to the histogram for continuous data that comes from an underlying smooth distribution.

## Usage

```@docs
geom_density
stat_density
```

## Examples

```@setup geom_density
using Main.ExampleData
```

```@example geom_density
ggplot(diamonds, @aes(carat)) + geom_density()
```

Map the values to y to flip the orientation:

```@example geom_density
ggplot(diamonds, @aes(y = carat)) + geom_density()
```

```@example geom_density
ggplot(diamonds, @aes(carat)) + geom_density(adjust = 1 / 5)
```

```@example geom_density
ggplot(diamonds, @aes(carat)) + geom_density(adjust = 5)
```

```@example geom_density
ggplot(diamonds, @aes(depth, colour = cut)) + geom_density() + xlim(55, 70)
```

```@example geom_density
ggplot(diamonds, @aes(depth, fill = cut, colour = cut)) + geom_density(alpha = 0.1) + xlim(55, 70)
```

Stacked density plots: if you want to create a stacked density plot, you probably want to 'count' (density * n) variable instead of the default density:

```@example geom_density
ggplot(diamonds, @aes(carat, after_stat(count), fill = cut)) + geom_density(position = "stack")
```

You can use position="fill" to produce a conditional density estimate:

```@example geom_density
ggplot(diamonds, @aes(carat, after_stat(count), fill = cut)) + geom_density(position = "fill")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_density`](https://ggplot2.tidyverse.org/reference/geom_density.html)
