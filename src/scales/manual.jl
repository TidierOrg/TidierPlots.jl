is_scale_value(scale) = scale in ("color", "fill") ? (x -> !(x isa AbstractString) || is_color(x)) :
                        scale == "shape" ? is_shape :
                        scale == "linetype" ? (x -> !(x isa AbstractString) || haskey(_linetype_names, x)) :
                        (x -> !(x isa AbstractString))

"""
    scale_color_manual(; values, name, breaks, labels, limits, na_value, guide)
    scale_shape_manual(; values, ...)

Choose the values that are used for each category. There are versions for `color` (or `colour`), `fill`,
`shape`, `linetype`, `size`, `linewidth` and `alpha`.

# Arguments

- `values`: a vector, in the order of the categories, or a `Dict` (or pairs) from categories to values
- `name`: the title of the legend
- `breaks`: the categories that are in the legend, in this order
- `labels`: how categories are written in the legend: a vector with a label for each of the `breaks`, a
  `Dict`, or a function
- `limits`: the categories that are part of the scale, in the order of `values`. Others are missing values
- `na_value`: what missing values look like. They are not drawn if `na_translate = false`

# Examples

```julia
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point()
p + scale_color_manual(values = ["red", "blue", "green"])
p + scale_color_manual(values = Dict("Gentoo" => "red", "Adelie" => "blue", "Chinstrap" => "green"))
p + scale_color_manual("Kind", values = ["red", "blue", "green"],
    breaks = ["Gentoo", "Adelie"], labels = ["G", "A"])
```
"""
scale_color_manual = aesthetic_scale_template("color", "manual"; known=[:values], isvalue=is_scale_value("color"))
scale_colour_manual = scale_color_manual
scale_fill_manual = aesthetic_scale_template("fill", "manual"; known=[:values], isvalue=is_scale_value("fill"))
scale_shape_manual = aesthetic_scale_template("shape", "manual"; known=[:values], isvalue=is_scale_value("shape"))
scale_linetype_manual = aesthetic_scale_template("linetype", "manual"; known=[:values], isvalue=is_scale_value("linetype"))
scale_size_manual = aesthetic_scale_template("size", "manual"; known=[:values], isvalue=is_scale_value("size"))
scale_linewidth_manual = aesthetic_scale_template("linewidth", "manual"; known=[:values], isvalue=is_scale_value("linewidth"))
scale_alpha_manual = aesthetic_scale_template("alpha", "manual"; known=[:values], isvalue=is_scale_value("alpha"))

const _manual_scales = Dict("color" => scale_color_manual, "colour" => scale_color_manual, "fill" => scale_fill_manual,
    "shape" => scale_shape_manual, "linetype" => scale_linetype_manual, "size" => scale_size_manual,
    "linewidth" => scale_linewidth_manual, "alpha" => scale_alpha_manual)

"""
    scale_discrete_manual(aesthetics; values, ...)

The same manual scale for several aesthetics, such as `["color", "fill"]`. See [`scale_color_manual`](@ref).
"""
function scale_discrete_manual(aesthetics, args...; kwargs...)
    names = aesthetics isa Union{AbstractString,Symbol} ? [aesthetics] : aesthetics
    scales = map(names) do a
        haskey(_manual_scales, string(a)) || throw(ArgumentError("There is no manual scale for $a."))
        _manual_scales[string(a)](args...; kwargs...)
    end
    return AxisOptions(Dict(), merge((s.palette for s in scales)...), merge((s.legend_options for s in scales)...))
end

scale_discrete_manual(plot::GGPlot, args...; kwargs...) = plot + scale_discrete_manual(args...; kwargs...)

# issue 247
@testitem "manual scales" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = only(find_axis(TidierPlots.as_GridLayout(p)).plots)
    group(p) = only(TidierPlots.as_GridLayout(p).content[2][2].content[1][2].kwargs[:entrygroups])
    legend_labels(p) = [e.label[] for e in group(p)[2]]
    legend_colors(p) = [RGB(Makie.to_value(only(e.elements).attributes[:markercolor])) for e in group(p)[2]]
    red, green, blue = RGB(1, 0, 0), RGB(0, 1, 0), RGB(0, 0, 1)

    df = DataFrame(x=1:3, y=1:3, cyl=[4, 6, 8], g=["a", "b", "c"])
    p = ggplot(df, @aes(x, y, color = cyl)) + geom_point()
    colors(p) = RGB.(drawn(p).kwargs[:color])

    named = Dict("8" => "red", "4" => "blue", "6" => "lime")
    @test colors(p + scale_color_manual(values=named)) == [blue, green, red]
    @test colors(p + scale_color_manual(named)) == [blue, green, red]
    @test colors(p + scale_colour_manual(values=[8 => "red", 4 => "blue", 6 => "lime"])) == [blue, green, red]
    # categories without a color are missing values
    @test colors(p + scale_color_manual(values=Dict(4 => "blue"), na_value="red")) == [blue, red, red]
    @test colors(p + scale_color_manual(values=named, limits=["4", "8"], na_value="black"))[2] == RGB(0, 0, 0)
    @test colors(p + scale_color_manual(values=["red", "blue"], limits=[8, 4], na_value="black")) == [blue, RGB(0, 0, 0), red]

    s = scale_color_manual(values=named, breaks=["8", "4"], labels=["eight", "four"])
    @test legend_labels(p + s) == ["eight", "four"]
    @test legend_colors(p + s) == [red, blue]
    @test legend_labels(p + scale_color_manual(values=named, labels=Dict(4 => "four"))) == ["four", "6", "8"]
    @test legend_labels(p + scale_color_manual(values=named, labels=v -> string.(v, " cyl"))) == ["4 cyl", "6 cyl", "8 cyl"]
    @test_throws "labels for the" draw_ggplot(p + scale_color_manual(values=named, labels=["a", "b"]))
    @test plot_will_render(p + s)

    q = ggplot(df, @aes(x, y))
    @test drawn(q + geom_point(@aes(shape = g)) + scale_shape_manual(values=["square", "cross", "plus"])).kwargs[:marker] == [:rect, :xcross, :cross]
    @test drawn(q + geom_point(@aes(size = g)) + scale_size_manual(values=Dict("a" => 5, "b" => 20, "c" => 9))).kwargs[:markersize] == [5, 20, 9]
    @test alpha.(drawn(q + geom_point(@aes(alpha = g)) + scale_alpha_manual(values=[0.5, 1, 0.25])).kwargs[:color]) == [0.5, 1, 0.25]
    lines = find_axis(TidierPlots.as_GridLayout(q + geom_segment(@aes(xend = x + 1, yend = y, linewidth = g)) + scale_linewidth_manual(values=[1, 3, 5]))).plots
    @test vcat([l.kwargs[:linewidth] for l in lines]...) in ([1, 3, 5], [1, 1, 3, 3, 5, 5])
    @test_throws ArgumentError draw_ggplot(q + geom_point(@aes(size = g)) + scale_size_manual(values=[1, 2]))

    both = q + geom_point(@aes(color = g, fill = g), strokewidth=2) + scale_discrete_manual(["color", "fill"], values=["red", "blue", "lime"])
    @test colors(both) == [red, blue, green] == RGB.(drawn(both).kwargs[:strokecolor])
    @test_throws ArgumentError scale_discrete_manual("x", values=[1])
end
