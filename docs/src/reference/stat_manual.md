# Manually compute transformations

`stat_manual()` takes a function that computes a data transformation for every group.

## Usage

```@docs
stat_manual
```

## Examples

```@setup stat_manual
using Main.ExampleData
```

```@example stat_manual
hull(d) = begin
    points = sortperm(collect(zip(d.x, d.y)))
    turn(a, b, c) = (d.x[b] - d.x[a]) * (d.y[c] - d.y[a]) - (d.y[b] - d.y[a]) * (d.x[c] - d.x[a])
    half(order) = foldl((h, i) -> (while length(h) > 1 && turn(h[end-1], h[end], i) <= 0; pop!(h); end; push!(h, i)), order, init = Int[])
    d[[half(points); half(reverse(points))], :]
end
ggplot(faithful, @aes(waiting, eruptions, colour = string(eruptions > 3))) +
    geom_point() +
    stat_manual(geom = "path", fun = hull)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`stat_manual`](https://ggplot2.tidyverse.org/reference/stat_manual.html)
