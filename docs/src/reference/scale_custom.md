# Scales from a function

`scale_custom()` uses a function that turns the values of a column into anything Makie accepts, such as colours or sizes. It is specific to TidierPlots.

## Usage

```@docs
scale_custom
```

## Examples

```@setup scale_custom
using Main.ExampleData
```

```@example scale_custom
colours(v) = [x > 30 ? "red" : "grey50" for x in v]
ggplot(mpg, @aes(displ, hwy, colour = hwy)) +
    geom_point() +
    scale_custom("color", colours)
```

The data in these examples is described in [Example data](data.md).
