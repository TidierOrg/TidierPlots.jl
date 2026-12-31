# Custom guides

This is a special guide that can be used to display any block of Makie alongside a plot.

## Usage

```@docs
guide_custom
```

## Examples

```@setup guide_custom
using Main.ExampleData
```

```@example guide_custom
ggplot(mpg, @aes(displ, hwy)) +
    geom_point() +
    guides(custom = guide_custom(Makie.SpecApi.Label(text = "Any block\nof Makie")))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`guide_custom`](https://ggplot2.tidyverse.org/reference/guide_custom.html)
