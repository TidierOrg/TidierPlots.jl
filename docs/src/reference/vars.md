# Quote faceting variables

`@vars()` is similar to `@aes()`, and chooses the columns for [`facet_wrap()`](facet_wrap.md) and [`facet_grid()`](facet_grid.md). It can contain expressions. `vars()` is an ordinary function, which takes symbols.

## Usage

```@docs
vars
```

## Examples

```@setup vars
using Main.ExampleData
```

```@example vars
p = ggplot(mtcars, @aes(wt, disp)) + geom_point()
p + facet_wrap(@vars(vs, am))
```

```@example vars
p + facet_wrap(vars(:vs, :am))
```

Expressions can have a name:

```@example vars
p + facet_wrap(@vars(heavy = wt > 3))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [vars](https://ggplot2.tidyverse.org/reference/vars.html)
