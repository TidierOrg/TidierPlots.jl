# Useful labeller functions

Labeller functions are in charge of formatting the strip labels of facet grids and wraps. Most of them accept a `multi_line` argument to control whether multiple factors should be displayed on a single line separated with commas, or each on their own line.

## Usage

```@docs
label_value
label_wrap_gen
```

## Examples

```@setup labellers
using Main.ExampleData
```

```@example labellers
p = ggplot(mtcars, @aes(wt, mpg)) + geom_point()
# `label_value()` is the default
p + facet_grid(cols = @vars(cyl), labeller = label_value)
```

```@example labellers
p + facet_grid(cols = @vars(cyl), labeller = label_both)
```

```@example labellers
p + facet_grid(rows = @vars(am), cols = @vars(vs, cyl), labeller = label_context)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [labellers](https://ggplot2.tidyverse.org/reference/labellers.html)
