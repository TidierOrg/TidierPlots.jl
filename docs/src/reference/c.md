# Combine values into a vector

`c(1, 2, 3)` is the same as `[1, 2, 3]`, so that code from R needs fewer changes.

## Usage

```@docs
c
```

## Examples

```@setup c
using Main.ExampleData
```

```@example c
ggplot(mpg, @aes(displ, hwy)) + geom_point() + lims(x = c(2, 6))
```

The data in these examples is described in [Example data](data.md).
