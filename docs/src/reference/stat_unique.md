# Remove duplicates

Remove duplicates.

## Usage

```@docs
stat_unique
```

## Examples

```@setup stat_unique
using Main.ExampleData
```

```@example stat_unique
ggplot(mtcars, @aes(vs, am)) + geom_point(alpha = 0.1)
```

```@example stat_unique
ggplot(mtcars, @aes(vs, am)) + geom_point(alpha = 0.1, stat = "unique")
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`stat_unique`](https://ggplot2.tidyverse.org/reference/stat_unique.html)
