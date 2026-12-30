"""
    geom_qq(aes(sample = ...), ...)
    geom_qq_line(aes(sample = ...), ...)

Compare a variable to a normal distribution. `geom_qq` draws the quantiles of the sample against
the quantiles of the distribution, and `geom_qq_line` draws a line through the quartiles.

# Required Aesthetics

- `sample`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(sample = bill_length_mm)) + geom_qq() + geom_qq_line()
```
"""
geom_qq = geom_template("geom_qq", ["sample"], :Scatter;
    post_function=by_group(compute_qq), grouping_aes=[:color, :colour, :marker])

geom_qq_line = geom_template("geom_qq_line", ["sample"], :Lines;
    post_function=by_group(compute_qq_line), grouping_aes=[:color, :colour])

@testitem "geom_qq" setup = [TidierPlotsSetup] begin
    # the same values as qqnorm(1:5) in R
    df = DataFrame(sample=[5, 3, 1, 2, 4], group=1)
    out = TidierPlots.compute_qq(Dict(), Dict(), ["sample"], df)[4]
    @test out.x ≈ [-1.17976, -0.4972, 0, 0.4972, 1.17976] atol = 1e-4
    @test out.y == 1:5
    p = ggplot(penguins, @aes(sample = bill_length_mm)) + geom_qq() + geom_qq_line()
    @test plot_will_render(p)
    @test plot_will_render(ggplot(penguins, @aes(sample = bill_length_mm, color = species)) +
                           geom_qq() + geom_qq_line() + facet_wrap(:island))
end
