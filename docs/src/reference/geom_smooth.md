# Smoothed conditional means

Aids the eye in seeing patterns in the presence of overplotting.

## Usage

```@docs
geom_smooth
stat_smooth
```

## Examples

```@setup geom_smooth
using Main.ExampleData
```

```@example geom_smooth
ggplot(mpg, @aes(displ, hwy)) + geom_point() + geom_smooth()
```

If you need the fitting to be done along the y-axis set the orientation:

```@example geom_smooth
ggplot(mpg, @aes(displ, hwy)) + geom_point() + geom_smooth(orientation = "y")
```

Use span to control the "wiggliness" of the default loess smoother. The span is the fraction of points used to fit each local regression: small numbers make a wigglier curve, larger numbers make a smoother curve.

```@example geom_smooth
ggplot(mpg, @aes(displ, hwy)) + geom_point() + geom_smooth(span = 0.3)
```

Instead of a loess smooth, you can use any other modelling function:

```@example geom_smooth
ggplot(mpg, @aes(displ, hwy)) + geom_point() + geom_smooth(method = "lm", se = false)
```

Smooths are automatically fit to each group (defined by categorical aesthetics or the group aesthetic) and for each facet.

```@example geom_smooth
ggplot(mpg, @aes(displ, hwy, colour = class)) + geom_point() + geom_smooth(se = false, method = "lm")
```

```@example geom_smooth
ggplot(mpg, @aes(displ, hwy)) + geom_point() + geom_smooth(span = 0.8) + facet_wrap(@vars(drv))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_smooth`](https://ggplot2.tidyverse.org/reference/geom_smooth.html)
