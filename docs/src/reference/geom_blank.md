# Draw nothing

The blank geom draws nothing, but can be a useful way of ensuring common scales between different plots.

## Usage

```@docs
geom_blank
```

## Examples

```@setup geom_blank
using Main.ExampleData
```

```@example geom_blank
ggplot(mtcars, @aes(x = wt, y = mpg)) + geom_blank()
```

Make room for values that are not in the data:

```@example geom_blank
ggplot(mtcars, @aes(x = wt, y = mpg)) +
    geom_point() +
    geom_blank(@aes(x = wt, y = mpg), data = DataFrame(wt = [0, 6], mpg = [0, 40]))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_blank`](https://ggplot2.tidyverse.org/reference/geom_blank.html), [`expand_limits`](https://ggplot2.tidyverse.org/reference/expand_limits.html)
