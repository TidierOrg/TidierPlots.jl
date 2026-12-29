# Positions and coordinates

`position` moves the parts of a layer that overlap, and `coord_*` functions change how `x` and `y` are drawn.

## Positions

```@example positions_coords
using TidierPlots, DataFrames
penguins = penguins_data();

ggplot(penguins, @aes(x = species, fill = sex)) + geom_bar(position = "fill")
```

## Position functions

```@example positions_coords
df = DataFrame(x = ["a", "a", "b", "b"], g = ["u", "v", "u", "v"],
    y = [2, 3, 4, 3], lo = [1, 2.5, 3, 2], hi = [4, 5, 6, 4])
ggplot(df, @aes(x = x, y = y, ymin = lo, ymax = hi, color = g)) +
    geom_pointrange(position = position_dodge(width = 0.4))
```

## Boxes for a range

```@example positions_coords
ggplot(df, @aes(x = x, y = y, ymin = lo, ymax = hi, fill = g)) +
    geom_crossbar(position = "dodge")
```

## coord_flip

```@example positions_coords
ggplot(penguins, @aes(x = species)) + geom_bar() + coord_flip()
```

## coord_polar

```@example positions_coords
ggplot(penguins, @aes(x = species, fill = sex)) + geom_bar(width = 1) + coord_polar()
```

## coord_cartesian and coord_fixed

```@example positions_coords
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_point() + geom_abline(slope = 0.5, intercept = -5) +
    coord_cartesian(xlim = (40, 50))
```
