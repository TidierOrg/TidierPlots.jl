# Scales for shapes, aka glyphs

`scale_shape()` maps discrete variables to easily discernible shapes. Hollow shapes are used with `solid = false`. Continuous variables can be mapped with `scale_shape_binned()`.

## Usage

```@docs
scale_shape
```

## Examples

```@setup scale_shape
using Main.ExampleData
```

```@example scale_shape
dsmall = diamonds[1:540:end, :]
d = ggplot(dsmall, @aes(carat, price)) + geom_point(@aes(shape = cut), size = 14)
d + scale_shape(solid = true) # the default
```

```@example scale_shape
d + scale_shape(solid = false)
```

```@example scale_shape
d + scale_shape(name = "Cut of diamond")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_shape`](https://ggplot2.tidyverse.org/reference/scale_shape.html)
