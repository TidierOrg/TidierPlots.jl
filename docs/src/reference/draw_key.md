# Key glyphs for legends

Each geom has an associated function that draws the key when the geom needs to be displayed in a legend. These functions are called `draw_key_*()`, where `*` stands for the name of the respective key glyph. The key glyphs can be customized for individual geoms by providing a geom with the `key_glyph` argument.

## Usage

```@docs
draw_key_point
```

## Examples

```@setup draw_key
using Main.ExampleData
```

```@example draw_key
p = ggplot(economics_long, @aes(date, value01, color = variable))
# key glyphs can be specified by their name
p + geom_line(key_glyph = "timeseries")
```

Key glyphs can be specified via their drawing function:

```@example draw_key
p + geom_line(key_glyph = draw_key_rect)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`draw_key`](https://ggplot2.tidyverse.org/reference/draw_key.html)
