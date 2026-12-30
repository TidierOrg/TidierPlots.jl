# More geoms

## geom_hspan and geom_vspan

```@example geom_more
using TidierPlots, DataFrames
penguins = penguins_data();

ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_hspan(ymin = 16, ymax = 18, fill = "orange", alpha = 0.3) +
    geom_vspan(xmin = [35, 50], xmax = [40, 55], alpha = 0.2) +
    geom_point()
```

## geom_bracket

Categories on an axis are at 1, 2, 3, and so on.

```@example geom_more
compare = DataFrame(x = [1], xend = [2], y = [61], text = ["different"])

ggplot(penguins, @aes(x = species, y = bill_length_mm)) +
    geom_boxplot(fill = "lightblue") +
    geom_bracket(@aes(x = x, xend = xend, y = y, yend = y, label = text), data = compare, style = :square) +
    coord_cartesian(ylim = (30, 65))
```

## geom_arrows

```@example geom_more
moves = DataFrame(x = [1, 2, 1.5], y = [1, 1, 3], xend = [2, 3, 1], yend = [2, 1.5, 2], name = ["a", "b", "c"])

ggplot(moves, @aes(x = x, y = y, xend = xend, yend = yend, color = name)) + geom_arrows()
```

## geom_stem and geom_pointline

```@example geom_more
df = DataFrame(month = 1:5, change = [5, 3, -4, 2, -1], direction = ["up", "up", "down", "up", "down"])

ggplot(df, @aes(x = month, y = change, color = direction)) + geom_stem(size = 15)
```

```@example geom_more
ggplot(df, @aes(x = month, y = change)) + geom_pointline(size = 15)
```

## geom_waterfall

```@example geom_more
ggplot(df, @aes(x = month, y = change, fill = direction)) + geom_waterfall()
```

## geom_voronoi

```@example geom_more
points = DataFrame(x = rand(20), y = rand(20), z = rand(20))

ggplot(points, @aes(x = x, y = y, fill = z)) + geom_voronoi() + geom_point()
```
