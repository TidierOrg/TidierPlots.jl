# Raincloud plots

A cloud (the density), a boxplot, and the points as rain. In R, this is in the ggdist and ggrain packages.

## Usage

```@docs
geom_rainclouds
```

## Examples

```@setup geom_rainclouds
using Main.ExampleData
```

```@example geom_rainclouds
ggplot(penguins, @aes(species, body_mass_g)) + geom_rainclouds(size = 4)
```

```@example geom_rainclouds
ggplot(penguins, @aes(species, body_mass_g, color = species)) + geom_rainclouds(size = 4, plot_boxplots = false)
```

The data in these examples is described in [Example data](data.md).
