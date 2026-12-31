# Draw a function as a continuous curve

Computes and draws a function as a continuous curve. This makes it easy to superimpose a function on top of an existing plot. The function is called with a grid of evenly spaced values along the x axis, and the results are drawn (by default) with a line.

## Usage

```@docs
geom_function
```

## Examples

```@setup geom_function
using Main.ExampleData
```

`geom_function()` is useful for overlaying functions:

```@example geom_function
normal(x; mean = 0, sd = 1) = exp(-((x - mean) / sd)^2 / 2) / (sd * sqrt(2pi))
ggplot(DataFrame(x = randn(100)), @aes(x)) +
    geom_density() +
    geom_function(fun = normal, colour = "red")
```

To plot functions without data, specify range of x-axis:

```@example geom_function
base = ggplot() + xlim(-5, 5)
base + geom_function(fun = normal)
```

```@example geom_function
base + geom_function(fun = normal, args = (; mean = 2, sd = 0.5))
```

With `stat_function()`, you can use any geom:

```@example geom_function
base + stat_function(fun = normal, geom = "point")
```

```@example geom_function
base + stat_function(fun = normal, geom = "area", fill = "lightblue")
```

Using multiple functions:

```@example geom_function
base +
    geom_function(@aes(colour = "normal"), fun = normal) +
    geom_function(@aes(colour = "wide"), fun = x -> normal(x, sd = 2))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_function`](https://ggplot2.tidyverse.org/reference/geom_function.html)
