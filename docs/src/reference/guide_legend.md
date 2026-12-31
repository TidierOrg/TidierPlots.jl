# Legend guide

Legend type guide shows key (i.e., geoms) mapped onto values. Legend guides for various scales are integrated if possible.

## Usage

```@docs
guide_none
```

See also [`guide_legend`](@ref) for the arguments.

## Examples

```@setup guide_legend
using Main.ExampleData
```

```@example guide_legend
p = ggplot(mpg, @aes(displ, hwy, colour = class)) + geom_point()
# Title and layout
p + guides(colour = guide_legend(title = "Type", ncol = 2))
```

```@example guide_legend
p + guides(colour = guide_legend(position = "bottom", nrow = 1))
```

Keys that look different from the points:

```@example guide_legend
p + guides(colour = guide_legend(override_aes = Dict(:size => 30)))
```

```@example guide_legend
p + guides(colour = guide_legend(reverse = true))
```

```@example guide_legend
p + guides(colour = guide_none())
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`guide_legend`](https://ggplot2.tidyverse.org/reference/guide_legend.html), [`guide_none`](https://ggplot2.tidyverse.org/reference/guide_none.html)
