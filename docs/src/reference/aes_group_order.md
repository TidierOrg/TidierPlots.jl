# Aesthetics: grouping

The `group` aesthetic is by default set to the interaction of all discrete variables in the plot. This choice often partitions the data correctly, but when it does not, or when no discrete variable is used in the plot, you will need to explicitly define the grouping structure by mapping group to a variable that has a different value for each group.

## Examples

```@setup aes_group_order
using Main.ExampleData
```

The colour aesthetic makes groups. Use `string()` for numbers that are categories.

```@example aes_group_order
p = ggplot(mtcars, @aes(wt, mpg))
p + geom_point(@aes(colour = string(cyl)), size = 15)
```

```@example aes_group_order
ggplot(economics_long, @aes(date, value01)) + geom_line(@aes(linetype = variable))
```

In these data, the height of several children was measured at different ages:

```@example aes_group_order
growth = DataFrame([(subject = s, age = a, height = 140 + 3s + 6a + sin(5s * a)) for s in 1:8 for a in -1:0.25:1])
h = ggplot(growth, @aes(age, height))
# The default is not sufficient here. A single line tries to connect all the observations.
h + geom_line()
```

To fix this, use the group aesthetic to map a different line for each subject.

```@example aes_group_order
h + geom_line(@aes(group = subject))
```

A layer without the group fits one line across all children:

```@example aes_group_order
h + geom_line(@aes(group = subject)) + geom_smooth(method = "lm", se = false, colour = "blue", linewidth = 4)
```

The data in these examples is described in [Example data](data.md).

ggplot2 reference: [`aes_group_order`](https://ggplot2.tidyverse.org/reference/aes_group_order.html)
