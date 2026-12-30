# Distributions

More ways to show how values are distributed. See also `geom_histogram`, `geom_density` and `geom_boxplot`.

## geom_quasirandom

```@example geom_distributions
using TidierPlots, DataFrames
penguins = penguins_data();

ggplot(penguins, @aes(x = species, y = bill_length_mm, color = species)) + geom_quasirandom()
```

## geom_freqpoly

```@example geom_distributions
using TidierPlots, DataFrames
penguins = penguins_data();

ggplot(penguins, @aes(x = bill_length_mm, color = species)) +
    geom_freqpoly(binwidth = 2)
```

## stat_ecdf

```@example geom_distributions
ggplot(penguins, @aes(x = bill_length_mm, color = species)) + stat_ecdf()
```

## geom_qq and geom_qq_line

```@example geom_distributions
ggplot(penguins, @aes(sample = bill_length_mm, color = species)) +
    geom_qq() + geom_qq_line()
```

## geom_rug

```@example geom_distributions
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_point() + geom_rug()
```

## geom_count

```@example geom_distributions
ggplot(penguins, @aes(x = species, y = island)) + geom_count()
```

## geom_bin_2d

```@example geom_distributions
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_bin_2d()
```


## geom_hex

```@example geom_distributions
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_hex(bins = 15)
```

## geom_beeswarm

```@example geom_distributions
ggplot(penguins, @aes(x = species, y = body_mass_g, color = species)) + geom_beeswarm()
```

## geom_quantile

```@example geom_distributions
ggplot(penguins, @aes(x = bill_length_mm, y = body_mass_g, color = species)) +
    geom_point(alpha = 0.3) + geom_quantile(quantiles = [0.1, 0.5, 0.9])
```
