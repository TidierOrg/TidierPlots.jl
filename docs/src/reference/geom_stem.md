# Stems, and points with lines

`geom_stem()` draws points with a line to zero, and `geom_pointline()` connects points with lines.

## Usage

```@docs
geom_stem
geom_pointline
```

## Examples

```@setup geom_stem
using Main.ExampleData
```

```@example geom_stem
df = DataFrame(x = 1:10, y = [2, 4, 3, 6, 7, 5, 8, 6, 9, 7])
ggplot(df, @aes(x, y)) + geom_stem()
```

```@example geom_stem
ggplot(df, @aes(x, y)) + geom_pointline(color = "steelblue")
```

The data in these examples is described in [Example data](data.md).
