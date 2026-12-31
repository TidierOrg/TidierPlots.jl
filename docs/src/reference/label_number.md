# Labels for axes and legends

In R, these functions are in the scales package. They return a function that turns numbers (or other values) into text, for the `labels` argument of scales.

## Usage

```@docs
label_number
label_comma
label_percent
label_currency
label_date
label_log
label_scientific
label_ordinal
label_bytes
label_pvalue
label_wrap
```

## Examples

```@setup label_number
using Main.ExampleData
```

```@example label_number
p = ggplot(diamonds[1:54:end, :], @aes(carat, price)) + geom_point()
p + scale_y_continuous(labels = label_currency())
```

```@example label_number
p + scale_y_continuous(labels = label_scientific())
```

```@example label_number
p + scale_x_continuous(labels = label_number(suffix = " ct"))
```

The data in these examples is described in [Example data](data.md).
