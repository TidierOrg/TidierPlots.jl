# Dot plot

In a dot plot, the width of a dot corresponds to the bin width (or maximum width, depending on the binning algorithm), and dots are stacked, with each dot representing one observation.

## Usage

```@docs
geom_dotplot
```

## Examples

```@setup geom_dotplot
using Main.ExampleData
```

```@example geom_dotplot
ggplot(mtcars, @aes(x = mpg)) + geom_dotplot(binwidth = 1.5)
```

Use fixed-width bins:

```@example geom_dotplot
ggplot(mtcars, @aes(x = mpg)) + geom_dotplot(method = "histodot", binwidth = 1.5)
```

Some other stacking methods:

```@example geom_dotplot
ggplot(mtcars, @aes(x = mpg)) + geom_dotplot(binwidth = 1.5, stackdir = "center")
```

```@example geom_dotplot
ggplot(mtcars, @aes(x = mpg)) + geom_dotplot(binwidth = 1.5, stackdir = "centerwhole")
```

Examples with stacking along y axis instead of x axis:

```@example geom_dotplot
ggplot(mtcars, @aes(x = string(cyl), y = mpg)) + geom_dotplot(binaxis = "y", stackdir = "center", binwidth = 1)
```

```@example geom_dotplot
ggplot(mtcars, @aes(x = string(vs), fill = string(cyl), y = mpg)) +
    geom_dotplot(binaxis = "y", stackdir = "center", position = "dodge", binwidth = 1)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_dotplot`](https://ggplot2.tidyverse.org/reference/geom_dotplot.html)
