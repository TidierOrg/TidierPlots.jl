# Aesthetic specifications

```@setup specs
using Main.ExampleData
```

The values that aesthetics can have. This follows the [article of ggplot2](https://ggplot2.tidyverse.org/articles/ggplot2-specs.html) with the same name.

## Colour and fill

Almost every geom has either `colour`, `fill`, or both. `color` is another name for `colour`. They can be:

- a name, such as `"red"`. See the [list of names](https://juliagraphics.github.io/Colors.jl/stable/namedcolors/) of Colors.jl
- text in the form of `"#RRGGBB"`, or `"#RRGGBBAA"` for a transparent colour
- a colour from Colors.jl, such as `RGB(1, 0, 0)`

## Lines

### Line type

A line type can be a number or a name: 0 = blank, 1 = solid, 2 = dashed, 3 = dotted, 4 = dotdash, 5 = longdash, 6 = twodash.

```@example specs
names_ = ["solid", "dashed", "dotted", "dotdash", "longdash", "twodash"]
linetypes = DataFrame(y = 1:6, lty = names_)
ggplot(linetypes, @aes(y = y, yend = y)) +
    geom_segment(@aes(linetype = lty), x = 0, xend = 5) +
    scale_linetype_identity() +
    geom_text(@aes(label = lty), x = 0, hjust = 0, nudge_y = -0.25) +
    scale_y_reverse() +
    theme_void()
```

It can also be the lengths of the dashes and gaps, as 2, 4, 6, or 8 hexadecimal digits. `"33"` is three units on followed by three off, and `"3313"` is three units on, three off, one on, and three off.

```@example specs
linetypes = DataFrame(y = 1:9, lty = ["11", "18", "1f", "81", "88", "8f", "f1", "f8", "ff"])
ggplot(linetypes, @aes(y = y, yend = y)) +
    geom_segment(@aes(linetype = lty), x = 0, xend = 5) +
    scale_linetype_identity() +
    geom_text(@aes(label = lty), x = 0, hjust = 0, nudge_y = -0.25) +
    scale_y_reverse() +
    theme_void()
```

### Linewidth

The `linewidth` is in pixels, where ggplot2 uses a unit of about 0.75 mm.

### Line ends and joins

`linecap` and `joinstyle` are the names of Makie for `lineend` and `linejoin`. The ends can be `:butt` (the default), `:round` or `:square`, and the joins `:miter`, `:round` or `:bevel`.

```@example specs
df = DataFrame(x = 1:3, y = [4, 1, 9])
ggplot(df, @aes(x, y)) +
    geom_path(linewidth = 30, linecap = :round, joinstyle = :round) +
    geom_path(linewidth = 3, colour = "red")
```

## Points

### Shape

A shape can be a number from 0 to 25:

```@example specs
shapes = DataFrame(shape = 0:25, x = [i ÷ 5 for i in 0:25], y = [-(i % 5) for i in 0:25])
ggplot(shapes, @aes(x, y)) +
    geom_point(@aes(shape = shape), size = 25) +
    geom_text(@aes(label = shape), nudge_x = 0.25) +
    scale_shape_identity() +
    theme_void()
```

the name of the shape:

```@example specs
names_ = ["circle", "circle open", "circle filled", "circle cross", "circle plus", "square", "square open", "square filled",
    "square cross", "square plus", "diamond", "diamond open", "diamond filled", "diamond plus", "triangle", "triangle open",
    "triangle filled", "triangle down open", "triangle down filled", "plus", "cross", "asterisk"]
shapes = DataFrame(name = names_, x = [(i - 1) % 5 for i in 1:22], y = [-((i - 1) ÷ 5) for i in 1:22])
ggplot(shapes, @aes(x, y)) +
    geom_point(@aes(shape = name), size = 25) +
    geom_text(@aes(label = name), nudge_y = -0.35, size = 12) +
    expand_limits(x = [-0.4, 4.4]) +
    scale_shape_identity() +
    theme_void()
```

a single character, which is then used as the symbol, or a marker of Makie, such as `:star5`.

### Size and stroke

The `size` is the width of the point in pixels, and `stroke` is the width of its outline. The outline is `colour`, and the inside is `fill`, for shapes from 21 to 25.

```@example specs
sizes = DataFrame([(size = s, stroke = w) for s in 10:10:40 for w in 0:2:6])
ggplot(sizes, @aes(size, stroke, size = size, stroke = stroke)) +
    geom_point(shape = 21, fill = "red") +
    scale_size_identity()
```

## Text

### Font family and face

`family` is the name of a font that is installed. `fontface` is one of `"plain"`, `"bold"`, `"italic"` and `"bold.italic"`.

```@example specs
faces = DataFrame(y = 4:-1:1, face = ["plain", "bold", "italic", "bold.italic"])
ggplot(faces, @aes(1, y)) +
    geom_text(@aes(label = face, fontface = face), size = 25)
```

### Font size

The size of text is in pixels.

### Justification

`hjust` and `vjust` are a name (`"top"`, `"middle"`, `"bottom"`, `"left"`, `"center"`, `"right"`) or a number between 0 and 1. 0 is left or bottom, and 1 is right or top.

```@example specs
just = DataFrame([(hjust = h, vjust = v, label = "$h, $v") for h in (0, 0.5, 1) for v in (0, 0.5, 1)])
ggplot(just, @aes(hjust, vjust)) +
    geom_point(colour = "grey70", size = 20) +
    geom_text(@aes(label = label, hjust = hjust, vjust = vjust))
```
