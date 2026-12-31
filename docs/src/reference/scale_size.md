# Scales for area or radius

`scale_size()` scales area, `scale_radius()` scales radius. The size aesthetic is most commonly used for points and text, and humans perceive the area of points (not their radius), so this provides for optimal perception. `scale_size_area()` ensures that a value of 0 is mapped to a size of 0. `scale_size_binned()` is a binned version of `scale_size()` that scales by area. Sizes are in pixels.

## Usage

```@docs
scale_size
```

## Examples

```@setup scale_size
using Main.ExampleData
```

```@example scale_size
p = ggplot(mpg, @aes(displ, hwy, size = hwy)) + geom_point()
p
```

```@example scale_size
p + scale_size("Highway mpg")
```

```@example scale_size
p + scale_size(range = (0, 30))
```

If you want zero value to have zero size, use `scale_size_area`:

```@example scale_size
p + scale_size_area()
```

Binning can sometimes make it easier to match the scaled data to the legend:

```@example scale_size
p + scale_size_binned()
```

This is most useful when size is a count:

```@example scale_size
ggplot(mpg, @aes(class, cyl)) + geom_count() + scale_size_area()
```

If you want to map size to radius (usually bad idea), use `scale_radius`:

```@example scale_size
p + scale_radius()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_size`](https://ggplot2.tidyverse.org/reference/scale_size.html)
