# Save a plot

`ggsave()` is a convenient function for saving a plot. It defaults to saving the last plot that you displayed. It also guesses the type of graphics device from the extension.

## Usage

```@docs
ggsave
```

## Examples

```@setup ggsave
using Main.ExampleData
```

```julia
p = ggplot(mtcars, @aes(mpg, wt)) + geom_point()
ggsave("mtcars.pdf", p)
ggsave("mtcars.png")
```

Setting dimensions of the plot:

```julia
ggsave("mtcars.pdf", p, width = 4, height = 4, units = "in")
ggsave("mtcars.png", p, width = 20, height = 20, units = "cm", dpi = 300)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [ggsave](https://ggplot2.tidyverse.org/reference/ggsave.html)
