"""
    geom_density(aes(...), ...)
    geom_density(plot::GGPlot, aes(...), ...)

Represent data as a smooth density curve.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Band)

# Required Aesthetics

- `x`, or `y` for a density along the y-axis

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour` (the outline), `fill`, `group`, `linetype`

# Optional Arguments

- `position`: "identity" (default), "stack" or "fill"
- `adjust=1`: multiplies the bandwidth, so that numbers below 1 give more detail
- `bw`: the bandwidth, as a number or a rule of R: "nrd0" (default) or "nrd"
- `kernel`: "gaussian" (default), "epanechnikov", "rectangular", "triangular", "biweight", "cosine" or "optcosine"
- `n=512`: the number of points at which the density is calculated
- `trim=false`: whether the density of each group ends at the range of the group, instead of the range of all data
- `bounds=(-Inf, Inf)`: values that are known to be the limits of the variable
- `outline_type`: "upper" (default), "lower", "both" or "full"
- `color` / `colour`, `fill`, `alpha`, `linetype`, `linewidth`

# Calculated variables (see [`after_stat`](@ref))

- `density`, `count` (density times the number of points), `scaled` and `ndensity` (with a maximum of 1),
  `wdensity` (density times the sum of the weights), `n`

# Examples

```julia
penguins = penguins_data();

ggplot(penguins, @aes(x = bill_length_mm)) + geom_density()

ggplot(penguins, @aes(x = bill_length_mm, fill = species)) + geom_density(alpha = 0.5, adjust = 0.5)

ggplot(penguins, @aes(x = bill_length_mm, y = after_stat(count), fill = species)) + geom_density(position = "stack")
```
"""
geom_density = geom_template("geom_density", ["x"], :Ribbon;
    post_function=compute_density,
    extra_args=Dict{Any,Any}("outline_type" => "upper"),
    grouping_aes=[:color, :strokecolor, :linestyle],
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))

@testitem "geom_density" setup = [TidierPlotsSetup] begin
    @test plot_will_render(ggplot(penguins, @aes(x = body_mass_g)) + geom_density())
    p = ggplot(penguins)
    mapping = aes(x=:bill_length_mm, color=:sex, fill=:species)
    @test plot_images_equal(p + geom_density(mapping, strokewidth=1), p + geom_density(mapping))
end
