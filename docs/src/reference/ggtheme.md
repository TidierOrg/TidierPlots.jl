# Complete themes

These are complete themes which control all non-data display. Use [`theme()`](theme.md) if you just need to tweak the display of an existing theme.

`theme_light()`, `theme_dark()`, `theme_minimal()` and `theme_black()` are the ones of Makie, and look different from the themes of ggplot2 with the same names.

## Usage

```@docs
theme_gray
```

## Examples

```@setup ggtheme
using Main.ExampleData
```

```@example ggtheme
cars = transform(mtcars, :vs => ByRow(v -> v == 0 ? "V-shaped" : "Straight") => :vs, :am => ByRow(v -> v == 0 ? "Automatic" : "Manual") => :am)
p1 = ggplot(cars) +
    geom_point(@aes(x = wt, y = mpg, colour = string(gear))) +
    labs(
        title = "Fuel economy declines as weight increases",
        caption = "Data from the 1974 Motor Trend US magazine.",
        x = "Weight (1000 lbs)",
        y = "Fuel economy (mpg)",
        colour = "Gears"
    )
p1 + theme_gray() # the default
```

```@example ggtheme
p1 + theme_bw()
```

```@example ggtheme
p1 + theme_linedraw()
```

```@example ggtheme
p1 + theme_light()
```

```@example ggtheme
p1 + theme_dark()
```

```@example ggtheme
p1 + theme_minimal()
```

```@example ggtheme
p1 + theme_classic()
```

```@example ggtheme
p1 + theme_void()
```

Theme examples with panels:

```@example ggtheme
p2 = p1 + facet_grid(rows = @vars(vs), cols = @vars(am))
p2 + theme_bw()
```

```@example ggtheme
p2 + theme_classic()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [ggtheme](https://ggplot2.tidyverse.org/reference/ggtheme.html)
