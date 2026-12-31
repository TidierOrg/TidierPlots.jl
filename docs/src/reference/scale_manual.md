# Create your own discrete scale

These functions allow you to specify your own set of mappings from levels in the data to aesthetic values.

## Usage

```@docs
scale_color_manual
scale_discrete_manual
```

## Examples

```@setup scale_manual
using Main.ExampleData
```

```@example scale_manual
p = ggplot(mtcars, @aes(mpg, wt)) + geom_point(@aes(colour = string(cyl)))
p + scale_colour_manual(values = ["red", "blue", "green"])
```

It's recommended to use a dictionary:

```@example scale_manual
cols = Dict("8" => "red", "4" => "blue", "6" => "darkgreen", "10" => "orange")
p + scale_colour_manual(values = cols)
```

You can set color and fill aesthetics at the same time:

```@example scale_manual
ggplot(mtcars, @aes(mpg, wt, colour = string(cyl), fill = string(cyl))) +
    geom_point(shape = 21, alpha = 0.5, size = 12) +
    scale_discrete_manual(["colour", "fill"], values = cols)
```

As with other scales you can use breaks to control the appearance of the legend.

```@example scale_manual
p + scale_colour_manual(values = cols, breaks = ["4", "6", "8"], labels = ["four", "six", "eight"])
```

And limits to control the possible values of the scale:

```@example scale_manual
p + scale_colour_manual(values = cols, limits = ["4", "8"])
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_manual`](https://ggplot2.tidyverse.org/reference/scale_manual.html)
