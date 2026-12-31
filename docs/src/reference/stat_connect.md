# Connect observations

Connect successive points with lines of different shapes.

## Usage

```@docs
stat_connect
```

## Examples

```@setup stat_connect
using Main.ExampleData
```

```@example stat_connect
ggplot(economics[1:20, :], @aes(date, unemploy)) +
    geom_point() +
    stat_connect(connection = "hv") +
    stat_connect(connection = "mid", colour = "blue")
```

A connection can be a matrix with the steps between two points:

```@example stat_connect
x = range(0, 1, length = 20)[2:end]
smooth = [x (x .^ 2 .* (3 .- 2 .* x))]
ggplot(economics[1:20, :], @aes(date, unemploy)) + geom_point() + stat_connect(connection = smooth)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`stat_connect`](https://ggplot2.tidyverse.org/reference/stat_connect.html)
