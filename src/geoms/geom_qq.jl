"""
    geom_qq(aes(sample = ...), ...)
    geom_qq_line(aes(sample = ...), ...)

Compare a variable to a normal distribution, or to another one. `geom_qq` draws the quantiles of the sample against
the quantiles of the distribution, and `geom_qq_line` draws a line through the quartiles.

# Required Aesthetics

- `sample`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `distribution`: a distribution from Distributions.jl such as `TDist(3)`, or its type or name with the parameters in `dparams`. A
  function that calculates quantiles from probabilities also works. The default is the normal distribution
- `dparams`: the parameters, such as `(3,)` or `(df = 3,)`
- `line_p=(0.25, 0.75)`: the probabilities of the two quantiles that the line goes through
- `fullrange=false`: whether the lines of all groups are as long as the one of the largest group

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(sample = bill_length_mm)) + geom_qq() + geom_qq_line()
```
"""
geom_qq = geom_template("geom_qq", ["sample"], :Scatter;
    post_function=by_group(compute_qq), grouping_aes=[:color, :colour, :marker])

geom_qq_line = geom_template("geom_qq_line", ["sample"], :Lines;
    post_function=compute_qq_lines, grouping_aes=[:color, :colour])

# issue 239
@testitem "geom_qq with other distributions" setup=[TidierPlotsSetup] begin
    import Distributions: Exponential, TDist, quantile
    df = DataFrame(sample=[5, 3, 1, 2, 4], group=1)
    qq(; k...) = TidierPlots.compute_qq(Dict(), Dict{Symbol,Any}(k...), ["sample"], df)[4].x
    @test qq(distribution=Exponential, dparams=(2,)) == quantile.(Exponential(2), TidierPlots.plotting_positions(5))
    @test qq(distribution=TDist(3)) == qq(distribution="TDist", dparams=(df=3,)) == qq(distribution=TDist, dparams=[3])
    @test qq(distribution=sqrt) == sqrt.(TidierPlots.plotting_positions(5))
    @test_throws ArgumentError qq(distribution=3)
    p = ggplot(penguins, @aes(sample = body_mass_g, color = species))
    @test plot_will_render(p + geom_qq(distribution=TDist, dparams=(df=5,)) + geom_qq_line(distribution=TDist, dparams=(df=5,), line_p=(0.1, 0.9), fullrange=true))
end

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
