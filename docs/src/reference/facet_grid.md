# Lay out panels in a grid

`facet_grid()` forms a matrix of panels defined by row and column faceting variables. It is most useful when you have two discrete variables, and all combinations of the variables exist in the data. If you have only one variable with many levels, try [`facet_wrap()`](facet_wrap.md).

## Usage

```@docs
facet_grid
```

## Examples

```@setup facet_grid
using Main.ExampleData
```

```@example facet_grid
p = ggplot(mpg, @aes(displ, cty)) + geom_point()
# Use vars() to supply variables from the dataset:
p + facet_grid(rows = @vars(drv))
```

```@example facet_grid
p + facet_grid(cols = @vars(cyl))
```

```@example facet_grid
p + facet_grid(rows = @vars(drv), cols = @vars(cyl))
```

To change plot order of facet grid, use the order of a categorical column. To change the plot order without changing data, use a [labeller](labeller.md). If you combine a facetted dataset with a dataset that lacks those faceting variables, the data will be repeated across the missing combinations:

```@example facet_grid
df = DataFrame(displ = mean(mpg.displ), cty = mean(mpg.cty))
p + facet_grid(cols = @vars(cyl)) + geom_point(data = df, colour = "red", size = 15)
```

When scales are constant, duplicated axes can be shown with or without labels:

```@example facet_grid
p + facet_grid(rows = @vars(drv), cols = @vars(cyl), axes = "all")
```

Free scales: you can also choose whether the scales should be constant across all panels, or whether they should be allowed to vary.

```@example facet_grid
mt = ggplot(mtcars, @aes(mpg, wt, colour = string(cyl))) + geom_point()
mt + facet_grid(rows = @vars(vs), cols = @vars(am), scales = "free")
```

If scales and space are free, then the mapping between position and values in the data will be the same across all panels.

```@example facet_grid
mt + facet_grid(rows = @vars(vs), cols = @vars(am), scales = "free", space = "free")
```

Margins: show summaries for the rows and columns:

```@example facet_grid
mt + facet_grid(rows = @vars(vs), cols = @vars(am), margins = true)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`facet_grid`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
