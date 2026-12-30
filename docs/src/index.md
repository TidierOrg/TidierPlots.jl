# TidierPlots.jl

## What is TidierPlots.jl?
TidierPlots.jl is a 100% Julia implementation of the R package [ggplot2](https://ggplot2.tidyverse.org/) powered by [Makie.jl](https://github.com/MakieOrg/Makie.jl).

`TidierPlots.jl` has three goals, which differentiate it from other plotting packages in Julia:

1.  **Stick as closely to tidyverse syntax and behaviour as possible:** Whereas other
    meta-packages introduce Julia-centric idioms for working with
    plots, this package’s goal is to reimplement ggplot
    in Julia. This currently just means that `TidierPlots.jl` gives the option for specifying `aes` with the macro `@es` to allow unquoted column references, but the use of macros may need to expand as more features are added.

2.  **Stay as compatible as possible with Makie.jl** This package is meant
    to be a thin wrapper around Makie's SpecApi syntax to help introduce R users to plotting in
    Julia.

3. **To Extend ggplot using julia-specific features where appropriate** as long as this does
    not confict with the first two goals. The package aims to behave exactly like ggplot
    unless told otherwise. Additional options and parameters that are not present in ggplot
    may be added, but options that are present in R's ggplot should behave the way they do in R.

## Installation

For the "stable" version, access the Pkg interface by pressing `]` at the `julia>` prompt, then type `add TidierPlots`.

For the development version, enter package mode, then:

```julia
add https://github.com/TidierOrg/TidierPlots.jl.git
```

TidierPlots will also be installed automatically if you `add Tidier`.

## What functions does TidierPlots.jl support?

TidierPlots.jl currently supports the top-level function `ggplot()`, plus:

Geoms:

- Bar plots: `geom_bar`, `geom_col`, `geom_histogram`, `geom_waterfall`
- Points: `geom_point`, `geom_jitter`, `geom_quasirandom`, `geom_beeswarm`
- Lines: `geom_path`, `geom_line`, `geom_step`, `geom_smooth`, `geom_quantile`, `geom_pointline`, `geom_stem`
- Reference lines: `geom_hline`, `geom_vline`, `geom_segment`, `geom_hspan`, `geom_vspan`
- Errors and ranges: `geom_errorbar`, `geom_errorbarh`, `geom_linerange`, `geom_pointrange`
- Areas: `geom_area`, `geom_ribbon`
- Distributions: `geom_boxplot`, `geom_violin`, `geom_density`, `geom_rainclouds`
- Contours: `geom_contour`, `geom_contour_filled`, `geom_density_2d`, `geom_density_2d_filled`
- Shapes: `geom_tile`, `geom_rect`, `geom_polygon`, `geom_hex`, `geom_voronoi`
- Maps: `geom_sf`
- Text: `geom_text`, `geom_label`
- Annotations: `geom_arrows`, `geom_bracket`
- Nothing: `geom_blank`

Makie Themes:

- `theme_ggplot2()` (the default)
- `theme_dark()`
- `theme_black()`
- `theme_light()`
- `theme_minimal()`

Scales:

- `scale_[x|y]_[continuous|log[ |2|10]|logit|pseudolog10|sqrt|reverse]`
- `scale_color_manual()` - set `values = c(c1, c2, c3, ...)`, accepts anything that can be parsed as a color by Colors.jl (named colors, hex values, etc.)
- `scale_color_[discrete|continuous|binned]()` - set `palette =` a [ColorSchemes.jl palette](https://juliagraphics.github.io/ColorSchemes.jl/stable/catalogue/) as a string or symbol. Also accepts ColorScheme objects directly.
- `scale_alpha`, `scale_size`, `scale_shape`, `scale_linewidth`

Additional Elements:

- `labs` and `lims`
- `facet_grid` and `facet_wrap`

## Display Options for Quarto, Jupyter, and Pluto.jl

Use the function `TidierPlots_set(option::String, value::Bool)` to control display options. The following options are supported:

- "plot_show" (default true). Enables `ggplot`-like behaviour where plots are displayed when created.
- "plot_log" (default true). Prints a text summary of the properties of the ggplot

You will likely want to disable both of these if you are working in a notebook environment. In [Pluto.jl](https://github.com/fonsp/Pluto.jl), you can get interactive plots (scroll, zoom, labels, etc.) using `WGLMakie` by including `WGLMakie.activate!()` as the first cell after your imports.

## Differences from ggplot2

The goal of this package is to allow you to write code that is as similar to ggplot2 code as possible. The only difference in basic usage is in the `aes()` function. TidierPlots.jl accepts two forms for aes specification, neither of which is *exactly* the same as ggplot2.

- Option 1: `aes` function, julia-style columns, e.g. `aes(x = :x, y = :y)` or `aes(:x, :y)`
- Option 2: `@aes` (or `@es`) macro, aes as in ggplot, e.g. `@aes(x = x, y = y)` or `@aes(x, y)`

If you use Option 1, functions can be applied to columns with the `=>` operator to form a `Pair{Symbol, Function}`, similar to how `DataFrames.jl` functions work.

```julia
my_fn(x) = x ./ 10

geom_point(aes(x = :x => my_fn))
```

Functions can take multiple columns as input. The following `geom_point` specification results in `x / y` (where `x` and `y` are the names of columns in a DataFrame) being plotted as the x axis of the graph:

```julia
my_new_fn(x, y) = x ./ y

geom_point(aes(x = [:x, :y] => my_new_fn))
```

With Option 2, functions will be interpreted using `TidierData.jl`:

```julia
# Macro aes equivalents to the above examples
geom_point(@aes(x = x / 10))
geom_point(@aes(x = x / y))
```

## Why would I use this instead of ggplot2?

**Right now, you probably wouldn't.** This package is still early in development, and is not ready for production use. However, there are a couple of advantages already and the list will hopefully get longer over time.

# What's Missing

Lots! Please feel free to file an issue and/or submit a pull request to add additional ggplot-based features. If it is in ggplot, we want to add it.
