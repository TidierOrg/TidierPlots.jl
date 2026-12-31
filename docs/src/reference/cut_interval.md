# Discretise numeric data into categorical

`cut_interval()` makes `n` groups with equal range, `cut_number()` makes `n` groups with (approximately) equal numbers of observations; `cut_width()` makes groups of width `width`.

## Usage

```@docs
cut_interval
```

## Examples

```@setup cut_interval
using Main.ExampleData
```

```@example cut_interval
ggplot(diamonds, @aes(cut_width(carat, 1), price)) + geom_boxplot()
```

```@example cut_interval
ggplot(diamonds, @aes(cut_number(carat, 5), price)) + geom_boxplot()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`cut_interval`](https://ggplot2.tidyverse.org/reference/cut_interval.html)
