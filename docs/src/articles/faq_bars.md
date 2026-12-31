# FAQ: Barplots

```@setup faq_bars
using Main.ExampleData
```

This follows the [article of ggplot2](https://ggplot2.tidyverse.org/articles/faq-bars.html) with the same name.

## Colors

### How can I change the color of the bars in my bar plot?

To give all bars the same color, use the `fill` argument:

```@example faq_bars
ggplot(mpg, @aes(x = drv)) + geom_bar(fill = "blue")
```

To give them a color that depends on a variable, map `fill` to it. `scale_fill_*()` functions choose the colors:

```@example faq_bars
ggplot(mpg, @aes(x = drv, fill = drv)) +
    geom_bar() +
    scale_fill_manual(values = ["purple", "orange", "darkblue"])
```

## Spacing and widths

### How can I increase the space between the bars in my bar plot?

Use a smaller `width`.

```@example faq_bars
ggplot(mpg, @aes(x = drv)) + geom_bar(width = 0.5)
```

### How can I remove the space between the bars and the x-axis?

Use the `expand` argument of the y scale. Here, there is no space below the bars, and the usual 5% above them:

```@example faq_bars
ggplot(mpg, @aes(x = drv)) +
    geom_bar() +
    scale_y_continuous(expand = expansion(mult = (0, 0.05)))
```

### How do I ensure that bars on a dodged bar plot have the same width?

They have the same width by default, which is different from ggplot2. Set `preserve = "total"` to make the *sum* of the widths the same at each position.

```@example faq_bars
ggplot(mpg, @aes(x = drv, fill = class)) + geom_bar(position = "dodge")
```

```@example faq_bars
ggplot(mpg, @aes(x = drv, fill = class)) + geom_bar(position = position_dodge(preserve = "total"))
```

## Stacked bar plots

### How can I create a stacked bar plot where each stack is scaled to sum to 100%?

Use `position = "fill"`, and `label_percent()` for the axis.

```@example faq_bars
ggplot(mpg, @aes(y = class, fill = drv)) +
    geom_bar(position = "fill") +
    scale_x_continuous(name = "percentage", labels = label_percent(accuracy = 1))
```

### How can I create a stacked bar plot based on data from a contingency table?

First reshape the data, so that there is one row for each combination of the variables. Then draw the bars with `geom_col()`.

```@example faq_bars
poll = DataFrame(
    party = ["Democrat", "Republican", "Independent"],
    agree = [20, 15, 10], disagree = [30, 20, 5], no_opinion = [20, 10, 0])
poll_longer = stack(poll, Not(:party), variable_name = "opinion", value_name = "n")
```

```@example faq_bars
ggplot(poll_longer, @aes(y = party, fill = opinion, x = n)) + geom_col()
```

To plot proportions instead of counts:

```@example faq_bars
ggplot(poll_longer, @aes(y = party, fill = opinion, x = n)) +
    geom_col(position = "fill") +
    xlab("proportion")
```

### How can I make a grouped bar plot?

Use `position = "dodge"`.

```@example faq_bars
survey = DataFrame(
    respondent = 1:4,
    q1 = ["Agree", "Disagree", "Agree", "Disagree"],
    q2 = ["Agree", "Agree", "Agree", "Disagree"],
    q3 = ["Disagree", "Disagree", "Disagree", "Agree"])
responses = stack(survey, Not(:respondent), variable_name = "question", value_name = "response")

ggplot(responses, @aes(x = question, fill = response)) + geom_bar(position = "dodge")
```

### How can I make a bar plot of group means?

Calculate the means first, and use `geom_col()`, or let `stat_summary()` calculate them:

```@example faq_bars
ggplot(mpg, @aes(x = drv, y = hwy)) + stat_summary(fun = "mean", geom = "bar")
```

## Axes and axis limits

### How can I show the bars within a given axis range?

In R, `ylim()` removes bars that start outside of the limits. In TidierPlots it only zooms, as [`coord_cartesian`](@ref) does. To remove values outside of the limits, use `oob = "censor"` in the scale.

```@example faq_bars
ggplot(mpg, @aes(x = drv)) + geom_bar() + ylim(20, 110)
```

Bars that do not start at 0 are deceiving. If the values can't be 0, points are better:

```@example faq_bars
df = DataFrame(x = ["A", "B", "C"], y = [1050, 1100, 1150])
ggplot(df, @aes(x, y)) + geom_point(size = 15)
```
