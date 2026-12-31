# Colour related aesthetics: colour, fill, and alpha

These aesthetics parameters change the colour (`colour` and `fill`) and the opacity (`alpha`) of geom elements on a plot. Almost every geom has either colour or fill (or both), as well as can have their alpha modified.

`colour` and `color` are the same. Colours can be names (`"red"`), hexadecimal codes (`"#00abff"`), or colours of Colors.jl. `"transparent"` is the same as `NA` in R.

## Examples

```@setup aes_colour_fill_alpha
using Main.ExampleData
```

```@example aes_colour_fill_alpha
p = ggplot(mtcars, @aes(string(cyl)))
p + geom_bar()
```

To change the interior colouring use fill aesthetic:

```@example aes_colour_fill_alpha
p + geom_bar(fill = "red")
```

Compare with the colour aesthetic which changes just the bar outline:

```@example aes_colour_fill_alpha
p + geom_bar(colour = "red")
```

Combining both, you can see the changes more clearly:

```@example aes_colour_fill_alpha
p + geom_bar(fill = "white", colour = "red")
```

```@example aes_colour_fill_alpha
p + geom_bar(fill = "transparent", colour = "#00abff")
```

Colouring scales differ depending on whether a discrete or continuous variable is being mapped. For example, when mapping fill to text, a discrete colour scale is used.

```@example aes_colour_fill_alpha
ggplot(mtcars, @aes(string(cyl), fill = string(vs))) + geom_bar()
```

When mapping fill to continuous variable a continuous colour scale is used.

```@example aes_colour_fill_alpha
ggplot(faithfuld, @aes(waiting, eruptions)) + geom_raster(@aes(fill = density))
```

Some geoms only use the colour aesthetic but not the fill aesthetic (e.g. `geom_line()`).

```@example aes_colour_fill_alpha
ggplot(economics, @aes(x = date, y = unemploy)) + geom_line(colour = "green")
```

For large datasets with overplotting the alpha aesthetic will make the points more transparent.

```@example aes_colour_fill_alpha
df = DataFrame(x = randn(5000), y = randn(5000))
ggplot(df, @aes(x, y)) + geom_point(alpha = 1 / 10)
```

Alpha can also be used to add shading.

```@example aes_colour_fill_alpha
terms = rename(presidential, :end => :stop)
terms = terms[terms.start .> Date(1968), :]
lo, hi = extrema(economics.unemploy)
ggplot(economics, @aes(x = date, y = unemploy)) +
    geom_rect(@aes(xmin = start, xmax = stop, fill = party), ymin = lo, ymax = hi, data = terms, alpha = 0.3, inherit_aes = false) +
    geom_line()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`aes_colour_fill_alpha`](https://ggplot2.tidyverse.org/reference/aes_colour_fill_alpha.html)
