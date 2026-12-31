# Extract alt text from a plot

This function returns a text that describes the plot for people who can't see it. Set it with `labs(alt = ...)`.

## Usage

```@docs
get_alt_text
```

## Examples

```@setup get_alt_text
using Main.ExampleData
```

```@example get_alt_text
p = ggplot(mpg, @aes(displ, hwy)) + geom_point()
get_alt_text(p)
```

```@example get_alt_text
p = p + labs(title = "The plot title", alt = "A plot showing that larger engines use more fuel.")
get_alt_text(p)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`get_alt_text`](https://ggplot2.tidyverse.org/reference/get_alt_text.html)
