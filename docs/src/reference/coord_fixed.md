# Cartesian coordinates with fixed "aspect ratio"

A fixed scale coordinate system forces a specified ratio between the physical representation of data units on the axes. The ratio represents the number of units on the y-axis equivalent to one unit on the x-axis. The default, `ratio = 1`, ensures that one unit on the x-axis is the same length as one unit on the y-axis.

## Usage

```@docs
coord_fixed
```

## Examples

```@setup coord_fixed
using Main.ExampleData
```

```@example coord_fixed
p = ggplot(mtcars, @aes(mpg, wt)) + geom_point()
p + coord_fixed(ratio = 1)
```

```@example coord_fixed
p + coord_fixed(ratio = 5)
```

```@example coord_fixed
p + coord_fixed(xlim = (15, 30))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`coord_fixed`](https://ggplot2.tidyverse.org/reference/coord_fixed.html)
