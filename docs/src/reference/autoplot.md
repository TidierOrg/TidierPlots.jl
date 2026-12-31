# Plots of other types

Packages can add methods to `fortify()`, so that their types can be the data of a plot, and to `autoplot()` and `autolayer()`, which draw a complete plot or a layer for one type.

## Usage

```@docs
autoplot
fortify
```

## Examples

```@setup autoplot
using Main.ExampleData
```

```@example autoplot
struct Walk
    steps::Vector{Float64}
end
TidierPlots.fortify(w::Walk) = DataFrame(time = eachindex(w.steps), place = cumsum(w.steps))
TidierPlots.autoplot(w::Walk) = ggplot(w, @aes(time, place)) + geom_line()
autoplot(Walk(randn(100)))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [autoplot](https://ggplot2.tidyverse.org/reference/autoplot.html), [autolayer](https://ggplot2.tidyverse.org/reference/autolayer.html), [fortify](https://ggplot2.tidyverse.org/reference/fortify.html)
