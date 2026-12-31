# Arrows and brackets

`geom_arrows()` draws arrows from one point to another. `geom_bracket()` draws a bracket with a text, for example to mark a difference between two groups.

## Usage

```@docs
geom_arrows
geom_bracket
```

## Examples

```@setup geom_arrows
using Main.ExampleData
```

```@example geom_arrows
df = DataFrame(x = [1, 2], y = [1, 1], xend = [2, 3], yend = [2, 1.5])
ggplot(df, @aes(x, y, xend = xend, yend = yend)) + geom_arrows()
```

```@example geom_arrows
marks = DataFrame(x = 1, xend = 2, y = 61, text = "n.s.")
ggplot(penguins, @aes(species, bill_length_mm)) +
    geom_boxplot() +
    geom_bracket(@aes(x = x, xend = xend, y = y, yend = y, label = text), data = marks, style = :square, inherit_aes = false) +
    coord_cartesian(ylim = (30, 65))
```

The data in these examples is described in [Example data](data.md).
