# Connect observations

`geom_path()` connects the observations in the order in which they appear in the data. `geom_line()` connects them in order of the variable on the x axis. `geom_step()` creates a stairstep plot, highlighting exactly when changes occur. The `group` aesthetic determines which cases are connected together.

## Missing value handling
A missing value in the middle of a line breaks the line. Missing values at the start or the end are left out.

## Usage

```@docs
geom_path
geom_line
geom_step
```

## Examples

```@setup geom_path
using Main.ExampleData
```

`geom_line()` is suitable for time series:

```@example geom_path
ggplot(economics, @aes(x = date, y = unemploy)) + geom_line()
```

Separate by colour and use "timeseries" lines for two measures:

```@example geom_path
long = stack(economics, [:psavert, :uempmed])
ggplot(long, @aes(x = date, y = value, colour = variable)) + geom_line()
```

`geom_step()` is useful when you want to highlight exactly when the y value changes:

```@example geom_path
recent = economics[economics.date .> Date(2005), :]
ggplot(recent, @aes(x = date, y = unemploy)) + geom_line()
```

```@example geom_path
ggplot(recent, @aes(x = date, y = unemploy)) + geom_step(direction = "hv")
```

`geom_path()` lets you explore how two variables are related over time, e.g. unemployment and personal savings rate:

```@example geom_path
ggplot(economics, @aes(x = uempmed, y = psavert)) + geom_path()
```

Changing parameters:

```@example geom_path
ggplot(economics, @aes(x = date, y = unemploy)) + geom_line(colour = "red", linewidth = 3)
```

Missing values break the line:

```@example geom_path
gaps = DataFrame(x = 1:5, y1 = [1, 2, 3, 4, missing], y2 = [missing, 2, 3, 4, 5], y3 = [1, 2, missing, 4, 5])
ggplot(gaps, @aes(x = x, y = y3)) + geom_point() + geom_line()
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`geom_path`](https://ggplot2.tidyverse.org/reference/geom_path.html)
