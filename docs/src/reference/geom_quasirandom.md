# Beeswarms

In R, these are in the ggbeeswarm package. `geom_quasirandom()` moves points sideways so that they show the shape of the distribution, and `geom_beeswarm()` puts them next to each other without overlap.

## Usage

```@docs
geom_quasirandom
geom_beeswarm
position_quasirandom
```

## Examples

```@setup geom_quasirandom
using Main.ExampleData
```

```@example geom_quasirandom
p = ggplot(penguins, @aes(species, body_mass_g))
p + geom_quasirandom()
```

```@example geom_quasirandom
p + geom_beeswarm()
```

The data in these examples is described in [Example data](data.md).
