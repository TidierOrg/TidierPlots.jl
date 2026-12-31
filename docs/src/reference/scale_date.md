# Position scales for date/time data

These are the default scales for the three date/time class. These will usually be added automatically. To override manually, use `scale_*_date` for dates, `scale_*_datetime` for datetimes, and `scale_*_time` for times.

## Usage

```@docs
scale_x_date
scale_color_date
```

## Examples

```@setup scale_date
using Main.ExampleData
```

```@example scale_date
df = DataFrame(date = Date(2024, 3, 1) .+ Day.(0:29), price = rand(30))
base = ggplot(df, @aes(date, price)) + geom_line()
base
```

```@example scale_date
base + scale_x_date(date_labels = "%b %d")
```

```@example scale_date
base + scale_x_date(date_breaks = "1 week", date_labels = "%d/%m")
```

```@example scale_date
base + scale_x_date(date_minor_breaks = "1 day")
```

Set limits:

```@example scale_date
base + scale_x_date(limits = (Date(2024, 3, 20), nothing))
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`scale_date`](https://ggplot2.tidyverse.org/reference/scale_date.html)
