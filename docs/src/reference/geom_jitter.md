# Jittered points

The jitter geom is a convenient shortcut for `geom_point(position = "jitter")`. It adds a small amount of random variation to the location of each point, and is a useful way of handling overplotting caused by discreteness in smaller datasets.

## Usage

```@docs
geom_jitter
```

## Examples

```@setup geom_jitter
using Main.ExampleData
```

```@example geom_jitter
p = ggplot(mpg, @aes(x = cyl, y = hwy))
p + geom_point()
```

```@example geom_jitter
p + geom_jitter()
```

Add aesthetic mappings:

```@example geom_jitter
p + geom_jitter(@aes(colour = class))
```

Use smaller width/height to emphasise categories:

```@example geom_jitter
ggplot(mpg, @aes(x = class, y = hwy)) + geom_jitter(width = 0.25)
```

Use [`position_jitter()`](position_jitter.md) with a `seed` to get the same plot every time:

```@example geom_jitter
p + geom_point(position = position_jitter(width = 0.2, seed = 1))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_jitter`](https://ggplot2.tidyverse.org/reference/geom_jitter.html)
