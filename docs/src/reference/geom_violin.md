# Violin plot

A violin plot is a compact display of a continuous distribution. It is a blend of [`geom_boxplot()`](geom_boxplot.md) and [`geom_density()`](geom_density.md): a violin plot is a mirrored density plot displayed in the same way as a boxplot.

## Usage

```@docs
geom_violin
stat_ydensity
```

## Examples

```@setup geom_violin
using Main.ExampleData
```

```@example geom_violin
p = ggplot(mtcars, @aes(string(cyl), mpg))
p + geom_violin()
```

Orientation follows the discrete axis:

```@example geom_violin
ggplot(mtcars, @aes(mpg, string(cyl))) + geom_violin()
```

```@example geom_violin
p + geom_violin() + geom_jitter(height = 0, width = 0.1)
```

Scale maximum width proportional to sample size:

```@example geom_violin
p + geom_violin(scale = "count")
```

Scale maximum width to 1 for all violins:

```@example geom_violin
p + geom_violin(scale = "width")
```

Default is to trim violins to the range of the data. To disable:

```@example geom_violin
p + geom_violin(trim = false)
```

Use a smaller bandwidth for closer density fit (default is 1).

```@example geom_violin
p + geom_violin(adjust = 0.5)
```

Add aesthetic mappings:

```@example geom_violin
p + geom_violin(@aes(fill = string(cyl)))
```

```@example geom_violin
p + geom_violin(@aes(fill = string(vs)))
```

Show quartiles:

```@example geom_violin
p + geom_violin(draw_quantiles = [0.25, 0.5, 0.75])
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_violin`](https://ggplot2.tidyverse.org/reference/geom_violin.html)
