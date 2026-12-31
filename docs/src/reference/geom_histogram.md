# Histograms and frequency polygons

Visualise the distribution of a single continuous variable by dividing the x axis into bins and counting the number of observations in each bin. Histograms (`geom_histogram()`) display the counts with bars; frequency polygons (`geom_freqpoly()`) display the counts with lines. Frequency polygons are more suitable when you want to compare the distribution across the levels of a categorical variable.

## Computed variables
- `after_stat(count)`: number of points in the bin
- `after_stat(density)`: density of points in the bin, scaled to integrate to 1
- `after_stat(ncount)`: count, scaled to a maximum of 1
- `after_stat(ndensity)`: density, scaled to a maximum of 1

## Usage

```@docs
geom_histogram
geom_freqpoly
stat_bin
```

## Examples

```@setup geom_histogram
using Main.ExampleData
```

```@example geom_histogram
ggplot(diamonds, @aes(x = carat)) + geom_histogram()
```

```@example geom_histogram
ggplot(diamonds, @aes(x = carat)) + geom_histogram(binwidth = 0.01)
```

```@example geom_histogram
ggplot(diamonds, @aes(x = carat)) + geom_histogram(bins = 200)
```

Rather than stacking histograms, it's easier to compare frequency polygons:

```@example geom_histogram
ggplot(diamonds, @aes(x = price, fill = cut)) + geom_histogram(binwidth = 500)
```

```@example geom_histogram
ggplot(diamonds, @aes(x = price, colour = cut)) + geom_freqpoly(binwidth = 500)
```

To make it easier to compare distributions with very different counts, put density on the y axis instead of the default count:

```@example geom_histogram
ggplot(diamonds, @aes(x = price, y = after_stat(density), colour = cut)) +
    geom_freqpoly(binwidth = 500)
```

Bins of unequal width, with density so that the area shows the count:

```@example geom_histogram
ggplot(diamonds, @aes(x = price, y = after_stat(density))) +
    geom_histogram(bins = [0, 500, 1000, 2000, 5000, 10000, 20000], fill = "steelblue")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_histogram`](https://ggplot2.tidyverse.org/reference/geom_histogram.html)
