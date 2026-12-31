# Differentiation related aesthetics: linetype, size, shape

The `linetype`, `linewidth`, `size`, and `shape` aesthetics modify the appearance of lines and/or points. They also apply to the outlines of polygons (`linetype` and `linewidth`) or to text (`size`).

- `linetype`: a number from 0 to 6, a name (`"blank"`, `"solid"`, `"dashed"`, `"dotted"`, `"dotdash"`, `"longdash"`, `"twodash"`), or hexadecimal digits with the lengths of dashes and gaps
- `linewidth` and `size`: in pixels, where ggplot2 uses millimeters
- `shape`: a number from 0 to 25, a name such as `"triangle"`, or a character. Makie's markers, such as `:star5`, also work

## Examples

```@setup aes_linetype_size_shape
using Main.ExampleData
```

```@example aes_linetype_size_shape
df = DataFrame(x = 1:10, y = 1:10)
p = ggplot(df, @aes(x, y))
p + geom_line(linetype = 2)
```

```@example aes_linetype_size_shape
p + geom_line(linetype = "dotdash")
```

An example with hex strings: "33" specifies three units on followed by three off and "3313" specifies three units on followed by three off followed by one on and finally three off.

```@example aes_linetype_size_shape
p + geom_line(linetype = "3313")
```

Mapping line type from a grouping variable:

```@example aes_linetype_size_shape
ggplot(economics_long, @aes(date, value01)) + geom_line(@aes(linetype = variable))
```

Linewidth examples:

```@example aes_linetype_size_shape
ggplot(economics, @aes(date, unemploy)) + geom_line(linewidth = 6)
```

Size examples:

```@example aes_linetype_size_shape
p = ggplot(mtcars, @aes(wt, mpg))
p + geom_point(size = 15)
```

```@example aes_linetype_size_shape
p + geom_point(@aes(size = qsec))
```

Shape examples:

```@example aes_linetype_size_shape
p + geom_point(shape = 5, size = 15)
```

```@example aes_linetype_size_shape
p + geom_point(shape = "k", size = 15)
```

```@example aes_linetype_size_shape
p + geom_point(@aes(shape = string(cyl)), size = 12)
```

A look at all 25 symbols. Symbols 21-25 have a fill. A layer that has both a `fill` and a `colour` uses the fill for the inside of every symbol.

```@example aes_linetype_size_shape
symbols = DataFrame(x = repeat(1:5, 5), y = repeat(1:5, inner = 5), z = 1:25)
ggplot(symbols, @aes(x, y)) +
    geom_point(@aes(shape = z), size = 25, colour = "red", fill = "grey80") +
    geom_text(@aes(label = z), position = position_nudge(x = 0.25)) +
    scale_shape_identity()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`aes_linetype_size_shape`](https://ggplot2.tidyverse.org/reference/aes_linetype_size_shape.html)
