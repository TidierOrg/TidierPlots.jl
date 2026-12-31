# Control aesthetic evaluation

Most aesthetics are mapped from variables found in the data. Sometimes, however, you want to delay the mapping until later in the rendering process. ggplot2 has three stages of the data that you can map aesthetics from, and three functions to control at which stage aesthetics should be evaluated.

`after_stat()` uses variables that are calculated by the layer, `after_scale()` uses the colours, sizes and so on that a scale has chosen, and `stage()` combines them. `from_theme()` uses the settings of [`element_geom()`](element.md).

## Usage

```@docs
after_stat
after_scale
stage
from_theme
```

## Examples

```@setup aes_eval
using Main.ExampleData
```

Default histogram display:

```@example aes_eval
ggplot(mpg, @aes(displ)) + geom_histogram(@aes(y = after_stat(count)))
```

Scale tallest bin to 1:

```@example aes_eval
ggplot(mpg, @aes(displ)) + geom_histogram(@aes(y = after_stat(count / maximum(count))))
```

Use a transparent version of colour for fill:

```@example aes_eval
ggplot(mpg, @aes(class, hwy)) +
    geom_boxplot(@aes(colour = class, fill = after_scale(RGBAf(colour, 0.4))))
```

Use stage to modify the scaled fill:

```@example aes_eval
ggplot(mpg, @aes(class, hwy)) +
    geom_boxplot(@aes(fill = stage(class, after_scale = RGBAf(fill, 0.4))))
```

Imitating a ridgeline plot:

```@example aes_eval
ggplot(mpg, @aes(cty, colour = string(cyl), fill = string(cyl))) +
    geom_ribbon(@aes(ymin = after_stat(group), ymax = after_stat(group + ndensity)), stat = "density", alpha = 0.3)
```

Labelling a bar plot:

```@example aes_eval
ggplot(mpg, @aes(class)) +
    geom_bar() +
    geom_text(@aes(y = after_stat(count + 2), label = after_stat(count)), stat = "count")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`aes_eval`](https://ggplot2.tidyverse.org/reference/aes_eval.html), [`from_theme`](https://ggplot2.tidyverse.org/reference/from_theme.html)
