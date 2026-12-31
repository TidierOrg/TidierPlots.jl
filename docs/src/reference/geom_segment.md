# Line segments and curves

`geom_segment()` draws a straight line between points (`x`, `y`) and (`xend`, `yend`). `geom_curve()` draws a curved line. See the underlying drawing function [`arrow()`](geom_segment.md) for arrow heads.

## Usage

```@docs
geom_segment
geom_curve
arrow
```

## Examples

```@setup geom_segment
using Main.ExampleData
```

```@example geom_segment
b = ggplot(mtcars, @aes(wt, mpg)) + geom_point()
df = DataFrame(x1 = 2.62, x2 = 3.57, y1 = 21.0, y2 = 15.0)
b +
    geom_curve(@aes(x = x1, y = y1, xend = x2, yend = y2, colour = "curve"), data = df) +
    geom_segment(@aes(x = x1, y = y1, xend = x2, yend = y2, colour = "segment"), data = df)
```

```@example geom_segment
b + geom_curve(@aes(x = x1, y = y1, xend = x2, yend = y2), data = df, curvature = -0.2)
```

```@example geom_segment
b + geom_curve(@aes(x = x1, y = y1, xend = x2, yend = y2), data = df, arrow = arrow())
```

A vector field:

```@example geom_segment
ggplot(seals, @aes(long, lat)) +
    geom_segment(@aes(xend = long + delta_long, yend = lat + delta_lat), arrow = arrow(length = 6))
```

You can also use `geom_segment()` to recreate a plot of counts as vertical lines:

```@example geom_segment
counts = combine(groupby(DataFrame(x = rand(0:12, 100)), :x), nrow => :Freq)
ggplot(counts, @aes(x = x, y = Freq)) + geom_segment(@aes(yend = 0, xend = x), linewidth = 15)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_segment`](https://ggplot2.tidyverse.org/reference/geom_segment.html)
