# Rectangles

`geom_rect()` and `geom_tile()` do the same thing, but are parameterised differently: `geom_tile()` uses the center of the tile and its size (`x`, `y`, `width`, `height`), while `geom_rect()` can use those or the locations of the corners (`xmin`, `xmax`, `ymin` and `ymax`). `geom_raster()` is a high performance special case for when all the tiles are the same size.

## Usage

```@docs
geom_raster
geom_rect
geom_tile
```

## Examples

```@setup geom_tile
using Main.ExampleData
```

The most common use for rectangles is to draw a surface. You always want to use `geom_raster` here because it's so much faster, and produces smaller output when saving to PDF:

```@example geom_tile
ggplot(faithfuld, @aes(waiting, eruptions)) + geom_raster(@aes(fill = density))
```

Interpolation smooths the surface & is most helpful when rendering images.

```@example geom_tile
ggplot(faithfuld, @aes(waiting, eruptions)) + geom_raster(@aes(fill = density), interpolate = true)
```

If you want to draw arbitrary rectangles, use `geom_tile()` or `geom_rect()`:

```@example geom_tile
df = DataFrame(x = repeat([2, 5, 7, 9, 12], 2), y = repeat([1, 2], inner = 5), z = string.(repeat(1:5, inner = 2)), w = repeat([4, 2, 2, 2, 4], 2))
ggplot(df, @aes(x, y)) + geom_tile(@aes(fill = z), colour = "grey50")
```

```@example geom_tile
ggplot(df, @aes(x, y, width = w)) + geom_tile(@aes(fill = z), colour = "grey50")
```

```@example geom_tile
ggplot(df, @aes(xmin = x - w / 2, xmax = x + w / 2, ymin = y, ymax = y + 1)) + geom_rect(@aes(fill = z), colour = "grey50")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_tile`](https://ggplot2.tidyverse.org/reference/geom_tile.html)
