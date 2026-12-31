# TidierPlots.jl

```@setup home
using Main.ExampleData
```

## Overview

TidierPlots.jl is a 100% Julia implementation of the R package [ggplot2](https://ggplot2.tidyverse.org/), powered by [Makie.jl](https://github.com/MakieOrg/Makie.jl). It is a system for declaratively creating graphics, based on the Grammar of Graphics. You provide the data, tell TidierPlots how to map variables to aesthetics and what graphical primitives to use, and it takes care of the details.

It has three goals:

1. **Stick as closely to tidyverse syntax and behaviour as possible.** Code that is written for ggplot2 should work after few changes.
2. **Stay as compatible as possible with Makie.jl.** Plots are drawn with Makie's SpecApi, and most options of Makie can be used.
3. **Extend ggplot2 with features of Julia where appropriate**, as long as this does not conflict with the first two goals.

## Installation

```julia
# The easiest way to get TidierPlots is to install the whole Tidier.jl:
using Pkg
Pkg.add("Tidier")

# Alternatively, install just TidierPlots:
Pkg.add("TidierPlots")

# Or the development version from GitHub:
Pkg.add(url = "https://github.com/TidierOrg/TidierPlots.jl.git")
```

## Usage

In most cases you start with `ggplot()`, supply a dataset and aesthetic mapping (with `@aes()`). You then add on layers (like `geom_point()` or `geom_histogram()`), scales (like `scale_colour_brewer()`), faceting specifications (like `facet_wrap()`) and coordinate systems (like `coord_flip()`).

```@example home
using TidierPlots

mpg = mpg_data()

ggplot(mpg, @aes(displ, hwy, colour = class)) +
    geom_point()
```

If you know ggplot2, read [Differences from ggplot2](differences.md). If you don't, [Get started](get_started.md) explains the parts of a plot. The [reference](reference/index.md) has all functions, in the same order as the one of ggplot2, with examples.

## Display options for Quarto, Jupyter, and Pluto.jl

`TidierPlots_set(option, value)` changes how plots are displayed:

- `"plot_show"` (default `true`): show plots when they are created, as in R
- `"plot_log"` (default `true`): print a text summary of the plot

You will likely want to turn both of these off in a notebook. In [Pluto.jl](https://github.com/fonsp/Pluto.jl), you can get interactive plots (scroll, zoom, labels, etc.) by including `WGLMakie.activate!()` as the first cell after your imports.

## Learning TidierPlots

There is no book about TidierPlots yet, but the ones about ggplot2 help with the ideas and most of the code:

- The Data Visualization and Communication chapters in [R for Data Science](https://r4ds.hadley.nz/)
- [The R Graphics Cookbook](https://r-graphics.org/), with recipes for common graphics
- [ggplot2: Elegant Graphics for Data Analysis](https://ggplot2-book.org/), which describes the theory

## Getting help

Please [open an issue](https://github.com/TidierOrg/TidierPlots.jl/issues) if something does not work, or if something from ggplot2 is missing. If it is in ggplot2, we want to add it.
