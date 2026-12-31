# Alpha transparency scales

Alpha-transparency scales are not tremendously useful, but can be a convenient way to visually down-weight less important observations.

## Usage

```@docs
scale_alpha
```

## Examples

```@setup scale_alpha
using Main.ExampleData
```

```@example scale_alpha
p = ggplot(mpg, @aes(displ, hwy)) + geom_point(@aes(alpha = year))
p
```

```@example scale_alpha
p + scale_alpha(range = (0.4, 0.8))
```

```@example scale_alpha
p + scale_alpha("cylinders")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_alpha`](https://ggplot2.tidyverse.org/reference/scale_alpha.html)
