# Line segments parameterised by location, direction and distance

This is a polar parameterisation of [`geom_segment()`](geom_segment.md). It is useful when you have variables that describe direction and distance. The angles start from east and increase counterclockwise.

## Usage

```@docs
geom_spoke
```

## Examples

```@setup geom_spoke
using Main.ExampleData
```

```@example geom_spoke
df = DataFrame([(x = x, y = y, angle = 2pi * rand(), speed = 0.1 + 0.4rand()) for x in 1:10 for y in 1:10])
ggplot(df, @aes(x, y)) + geom_point() + geom_spoke(@aes(angle = angle), radius = 0.5)
```

```@example geom_spoke
ggplot(df, @aes(x, y)) + geom_point() + geom_spoke(@aes(angle = angle, radius = speed))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_spoke`](https://ggplot2.tidyverse.org/reference/geom_spoke.html)
