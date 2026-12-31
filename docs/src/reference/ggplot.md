# Create a new ggplot

`ggplot()` starts a plot. It can hold the data frame and the aesthetics that all layers share. There are three common ways to use it:

- `ggplot(df, @aes(x = x, y = y))`: all layers use the same data and aesthetics. This is the usual way.
- `ggplot(df)`: all layers use the same data, but aesthetics differ from layer to layer.
- `ggplot()`: every layer has its own data and aesthetics.

## Usage

```@docs
ggplot
```

## Examples

```@setup ggplot
using Main.ExampleData
```

The sample means of three groups are drawn over the raw data. The first two layers of each plot are the same.

```@example ggplot
sample_df = DataFrame(group = repeat(["a", "b", "c"], inner = 10), value = randn(30))
group_means = combine(groupby(sample_df, :group), :value => mean => :group_mean)
ggplot(sample_df, @aes(x = group, y = value)) +
    geom_point() +
    geom_point(@aes(y = group_mean), data = group_means, colour = "red", size = 15)
```

Without shared aesthetics:

```@example ggplot
ggplot(sample_df) +
    geom_point(@aes(x = group, y = value)) +
    geom_point(@aes(x = group, y = group_mean), data = group_means, colour = "red", size = 15)
```

Without shared data:

```@example ggplot
ggplot() +
    geom_point(@aes(x = group, y = value), data = sample_df) +
    geom_point(@aes(x = group, y = group_mean), data = group_means, colour = "red", size = 15)
```

Geoms, scales and other parts also accept a plot as the first argument, so plots can be made with a pipe such as the one from Chain.jl:

```@example ggplot
geom_point(ggplot(mpg, @aes(x = displ, y = hwy)), @aes(colour = drv))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [ggplot](https://ggplot2.tidyverse.org/reference/ggplot.html)
