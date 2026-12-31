# Set guides for each scale

Guides for each scale can be set scale-by-scale with the `guide` argument, or en masse with `guides()`.

## Usage

```@docs
guides
```

## Examples

```@setup guides
using Main.ExampleData
```

```@example guides
dat = DataFrame(x = 1:5, y = 1:5, p = ["a", "b", "c", "d", "e"], q = ["1", "1", "2", "3", "3"], r = 1:5)
p = ggplot(dat, @aes(x, y, colour = p, size = r, shape = q)) + geom_point()
p
```

Show colorbar guide for colour, without the others:

```@example guides
ggplot(dat, @aes(x, y, colour = r)) + geom_point() + guides(colour = "colorbar")
```

Remove some guides:

```@example guides
p + guides(colour = "none", size = "none")
```

Set the guides:

```@example guides
p + guides(
    colour = guide_legend(order = 1, title = "Letters"),
    shape = guide_legend(order = 2, title = "Numbers"),
    size = guide_legend(order = 3, nrow = 1))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [guides](https://ggplot2.tidyverse.org/reference/guides.html)
