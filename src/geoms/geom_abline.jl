"""
    geom_abline(; slope = 1, intercept = 0, ...)
    geom_abline(plot::GGPlot, aes(...), ...)

Draw straight lines from a slope and an intercept, across the whole plot.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the columns that hold the `slope` and `intercept`, if there are several lines
- `slope`, `intercept`: numbers, or vectors of numbers
- `...`: other options (passed to Makie.ABLines)

# Optional Arguments

- `color` / `colour`
- `linewidth`
- `linestyle` / `linetype`
- `alpha`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_point() + geom_abline(slope = 0.5, intercept = -5, linetype = "dashed")
```
"""
function geom_abline(args...; kwargs...)
    aes_dict, args_dict = extract_aes(args, kwargs)
    args_dict["geom_name"] = "geom_abline"
    slope, intercept = pop!(args_dict, "slope", nothing), pop!(args_dict, "intercept", nothing)
    if !haskey(aes_dict, :slope) && !haskey(aes_dict, :intercept)
        s, i = something(slope, 1), something(intercept, 0)
        args_dict["data"] = DataFrame(__slope=s, __intercept=i)
        aes_dict[:slope] = :__slope => identity
        aes_dict[:intercept] = :__intercept => identity
        args_dict["inherit_aes"] = false
    end
    return build_geom(aes_dict, args_dict, ["intercept", "slope"], :ABLines;
        pre_function=handle_abline, grouping_aes=[:color, :colour])
end

function geom_abline(plot::GGPlot, args...; kwargs...)
    return plot + geom_abline(args...; kwargs...)
end

function handle_abline(aes_dict, args_dict, required_aes, plot_data)
    # the position of a line does not depend on the variables on the axes
    aes_dict = Dict{Symbol,Pair}(k => v for (k, v) in aes_dict if !(k in (:x, :y)))
    return (aes_dict, args_dict, required_aes, plot_data)
end

@testitem "geom_abline" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point()
    m = Makie.plot(Makie.SpecApi.GridLayout(Makie.SpecApi.Axis(plots=[
        Makie.PlotSpec(:Scatter, penguins.bill_length_mm, penguins.bill_depth_mm; color=:black),
        Makie.PlotSpec(:ABLines, [-5], [0.5]; color=:black)], xlabel="bill_length_mm", ylabel="bill_depth_mm")))
    @test plot_images_equal(p + geom_abline(slope=0.5, intercept=-5), m)
    @test plot_images_equal(geom_abline(p, slope=0.5, intercept=-5), m)
    lines = DataFrame(s=[0.2, 0.5], i=[10, -5], g=["a", "b"])
    @test plot_will_render(p + geom_abline(lines, aes(slope=:s, intercept=:i, color=:g)))
    @test plot_will_render(p + geom_abline(slope=[0.2, 0.5], intercept=[10, -5]) + coord_flip())
end
