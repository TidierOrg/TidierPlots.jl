# the ends of a span can be given as arguments, as for geom_hline
function span_geom(name, lower, upper, visual)
    function f(args...; kwargs...)
        aes_dict, args_dict = extract_aes(args, kwargs)
        args_dict["geom_name"] = name
        ends = (lower, upper)
        given = [haskey(args_dict, string(k)) for k in ends]
        if any(given)
            all(given) || throw(ArgumentError("$name needs both $lower and $upper"))
            values = [pop!(args_dict, string(k)) for k in ends]
            args_dict["data"] = DataFrame([k => v isa AbstractVector ? v : [v] for (k, v) in zip(ends, values)])
            foreach(k -> aes_dict[k] = k => identity, ends)
            args_dict["inherit_aes"] = false
        end
        return build_geom(aes_dict, args_dict, [string(lower), string(upper)], visual;
            special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor))
    end
    f(plot::GGPlot, args...; kwargs...) = plot + f(args...; kwargs...)
    return f
end

"""
    geom_hspan(; ymin, ymax, ...)
    geom_hspan(aes(...), ...)

Shade horizontal bands that are as wide as the plot.

# Required Aesthetics

- `ymin`, `ymax`: can also be given as arguments, as a number or a vector

# Optional Aesthetics (see [`aes`](@ref))

- `fill`

# Optional Arguments

- `fill`, `alpha`, `color` / `colour` (outline), `strokewidth`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_hspan(ymin = 16, ymax = 18, fill = "orange", alpha = 0.3) + geom_point()
```
"""
geom_hspan = span_geom("geom_hspan", :ymin, :ymax, :HSpan)

"""
    geom_vspan(; xmin, xmax, ...)
    geom_vspan(aes(...), ...)

Shade vertical bands that are as high as the plot. See [`geom_hspan`](@ref).

# Required Aesthetics

- `xmin`, `xmax`: can also be given as arguments, as a number or a vector

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_vspan(xmin = [35, 50], xmax = [40, 55], alpha = 0.2) + geom_point()
```
"""
geom_vspan = span_geom("geom_vspan", :xmin, :xmax, :VSpan)

@testitem "geom_hspan and geom_vspan" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point()
    spans(p) = TidierPlots.as_GridLayout(p).content[1][2].plots[end]
    h, v = p + geom_hspan(ymin=16, ymax=18, fill="red", alpha=0.3), p + geom_vspan(xmin=[35, 50], xmax=[40, 55])
    @test spans(h).args == [[16], [18]]
    @test spans(v).args == [[35, 50], [40, 55]]
    @test spans(h + coord_flip()).type == :VSpan
    @test spans(v + coord_flip()).type == :HSpan
    @test plot_will_render(h + coord_flip())
    @test plot_will_render(v + facet_wrap(:species))
    @test plot_images_equal(h, geom_hspan(p, ymin=16, ymax=18, fill="red", alpha=0.3))
    df = DataFrame(a=[1, 3], b=[2, 4], g=["u", "v"])
    @test plot_will_render(ggplot(df, @aes(xmin = a, xmax = b, fill = g)) + geom_vspan())
    @test_throws ArgumentError geom_hspan(ymin=1)
end
