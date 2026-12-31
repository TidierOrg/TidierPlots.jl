# Leave data as is

The identity statistic leaves the data unchanged.

## Usage

```@docs
stat_identity
stat_align
```

## Examples

```@setup stat_identity
using Main.ExampleData
```

```@example stat_identity
p = ggplot(mtcars, @aes(wt, mpg))
p + stat_identity()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`stat_identity`](https://ggplot2.tidyverse.org/reference/stat_identity.html)
