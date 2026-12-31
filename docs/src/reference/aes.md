# Construct aesthetic mappings

Aesthetic mappings describe how variables in the data are mapped to visual properties (aesthetics) of geoms. Aesthetic mappings can be set in `ggplot()` and in individual layers.

`@aes()` is written like `aes()` in R. `aes()` is an ordinary Julia function, which takes the names of columns as symbols.

## Expressions
Inside `@aes()`, functions are applied to every element, and `^` instead of `.^` works, because it uses TidierData.jl. In `aes()`, a calculation is a pair of the columns and a function of whole columns: `aes(x = :mpg => (v -> v .^ 2))`.

## Usage

```@docs
aes
```

## Examples

```@setup aes
using Main.ExampleData
```

`aes()` is passed to either `ggplot()` or a specific layer. Aesthetics supplied to `ggplot()` are used as defaults for every layer.

```@example aes
ggplot(mpg, @aes(displ, hwy)) + geom_point()
```

```@example aes
ggplot(mpg) + geom_point(aes(:displ, :hwy))
```

You can also map aesthetics to functions of variables:

```@example aes
ggplot(mpg, @aes(x = displ, y = hwy / cyl)) + geom_point()
```

```@example aes
ggplot(mpg, aes(x = :displ, y = [:hwy, :cyl] => ((a, b) -> a ./ b))) + geom_point()
```

Functions that make plots can use `aes()` with the names of columns in variables. `@aes()` uses the names as they are written.

```@example aes
scatter_by(data, x, y) = ggplot(data) + geom_point(aes(x, y))
scatter_by(mtcars, :disp, :drat)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [aes](https://ggplot2.tidyverse.org/reference/aes.html)
