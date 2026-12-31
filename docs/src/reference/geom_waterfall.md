# Waterfall charts

Shows how a total is made up of positive and negative values, each of which starts where the last one ended.

## Usage

```@docs
geom_waterfall
```

## Examples

```@setup geom_waterfall
using Main.ExampleData
```

```@example geom_waterfall
df = DataFrame(x = 1:5, y = [10, -3, 5, -4, 2])
ggplot(df, @aes(x, y)) + geom_waterfall()
```

The data in these examples is described in [Example data](data.md).
