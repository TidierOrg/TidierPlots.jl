# Jitter points to avoid overplotting

Counterintuitively adding random noise to a plot can sometimes make it easier to read. Jittering is particularly useful for small datasets with at least one discrete position.

## Usage

```@docs
position_jitter
```

## Examples

```@setup position_jitter
using Main.ExampleData
```

Jittering is useful when you have a discrete position, and a relatively small number of points:

```@example position_jitter
ggplot(mtcars, @aes(string(am), string(vs))) + geom_point(position = "jitter")
```

But the default amount of jittering may too much. Use `position_jitter()` to control the amount and the seed:

```@example position_jitter
ggplot(mtcars, @aes(string(am), string(vs))) + geom_point(position = position_jitter(width = 0.1, height = 0.1, seed = 1))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`position_jitter`](https://ggplot2.tidyverse.org/reference/position_jitter.html)
