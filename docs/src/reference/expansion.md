# Generate expansion vector for scales

This is a convenience function for generating scale expansion vectors for the `expand` argument of scales. The expansion vectors are used to add some space between the data and the axes.

## Usage

```@docs
expansion
```

## Examples

```@setup expansion
using Main.ExampleData
```

No space below the bars but 10% above them:

```@example expansion
ggplot(mtcars) +
    geom_bar(@aes(x = string(cyl))) +
    scale_y_continuous(expand = expansion(mult = (0, 0.1)))
```

Add 2 units of space on the left and right of the data:

```@example expansion
ggplot(subset(diamonds, :carat => ByRow(>(2))), @aes(cut, clarity)) +
    geom_jitter() +
    scale_x_discrete(expand = expansion(add = 2))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [expansion](https://ggplot2.tidyverse.org/reference/expansion.html)
