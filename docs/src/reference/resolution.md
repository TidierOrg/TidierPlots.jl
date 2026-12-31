# Compute the "resolution" of a numeric vector

The resolution is the smallest non-zero distance between adjacent values. If there is only one unique value, then the resolution is defined to be one.

## Usage

```@docs
resolution
```

## Examples

```@setup resolution
using Main.ExampleData
```

```@example resolution
(resolution(1:10), resolution((1:10) .- 0.5), resolution([1, 1, 10, 20, 50]))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [resolution](https://ggplot2.tidyverse.org/reference/resolution.html)
