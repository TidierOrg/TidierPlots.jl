# Construct labelling specification

This function makes it easy to assign different labellers to different factors. The labeller can be a function or it can be a `Dict` that will serve as lookup table.

## Usage

```@docs
labeller
as_labeller
```

## Examples

```@setup labeller
using Main.ExampleData
```

```@example labeller
p1 = ggplot(mtcars, @aes(x = mpg, y = wt)) + geom_point()
# You can assign different labellers to variables:
p1 + facet_grid(rows = @vars(vs), cols = @vars(am), labeller = labeller(vs = label_both, am = label_value))
```

Or whole margins:

```@example labeller
p1 + facet_grid(rows = @vars(vs), cols = @vars(am), labeller = labeller(rows = label_both, cols = label_value))
```

You can supply functions operating on strings:

```@example labeller
ggplot(msleep, @aes(x = sleep_total, y = awake)) +
    geom_point() +
    facet_wrap(@vars(conservation), labeller = labeller(conservation = uppercasefirst))
```

Or lookup tables:

```@example labeller
p1 + facet_wrap(@vars(am), labeller = as_labeller(Dict(0 => "automatic", 1 => "manual")))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [labeller](https://ggplot2.tidyverse.org/reference/labeller.html), [`as_labeller`](https://ggplot2.tidyverse.org/reference/as_labeller.html)
