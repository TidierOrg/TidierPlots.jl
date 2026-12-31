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
penguins = penguins_data();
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
    @test drawn(q + geom_point(@aes(shape = g)) + scale_shape_manual(values=["square", "cross", "plus"])).kwargs[:marker] == [:rect, TidierPlots._shape_numbers[4], TidierPlots._shape_numbers[3]]
    @test drawn(q + geom_point(@aes(size = g)) + scale_size_manual(values=Dict("a" => 5, "b" => 20, "c" => 9))).kwargs[:markersize] == [5, 20, 9]
    @test alpha.(drawn(q + geom_point(@aes(alpha = g)) + scale_alpha_manual(values=[0.5, 1, 0.25])).kwargs[:color]) == [0.5, 1, 0.25]
    lines = find_axis(TidierPlots.as_GridLayout(q + geom_segment(@aes(xend = x + 1, yend = y, linewidth = g)) + scale_linewidth_manual(values=[1, 3, 5]))).plots
    @test vcat([l.kwargs[:linewidth] for l in lines]...) in ([1, 3, 5], [1, 1, 3, 3, 5, 5])
    @test_throws ArgumentError draw_ggplot(q + geom_point(@aes(size = g)) + scale_size_manual(values=[1, 2]))

    both = q + geom_point(@aes(color = g, fill = g), strokewidth=2) + scale_discrete_manual(["color", "fill"], values=["red", "blue", "lime"])
    @test colors(both) == [red, blue, green] == RGB.(drawn(both).kwargs[:strokecolor])
    @test_throws ArgumentError scale_discrete_manual("x", values=[1])
end

"""
    scale_color_identity(; name, guide = "none", na_value)

Use the values in the data as they are, such as a column with the names of colors. There are versions for `color`
(or `colour`), `fill`, `shape`, `linetype`, `size`, `linewidth` and `alpha`. There is no legend, unless
`guide = "legend"`.
"""
scale_color_identity = aesthetic_scale_template("color", "identity")
scale_colour_identity = scale_color_identity
scale_fill_identity = aesthetic_scale_template("fill", "identity")
scale_shape_identity = aesthetic_scale_template("shape", "identity")
scale_linetype_identity = aesthetic_scale_template("linetype", "identity")
scale_size_identity = aesthetic_scale_template("size", "identity")
scale_linewidth_identity = aesthetic_scale_template("linewidth", "identity")
scale_alpha_identity = aesthetic_scale_template("alpha", "identity")

# issue 248
@testitem "color scales" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = only(find_axis(TidierPlots.as_GridLayout(p)).plots)
    guide(p) = TidierPlots.as_GridLayout(p).content[2][2].content[1][2].kwargs
    look(s, v) = s.palette[:color](v)
    viridis(t) = get(ColorSchemes.colorschemes[:viridis], t)
    df = DataFrame(x=1:4, y=1:4, z=[0.0, 1, 2, 10], g=["red", "blue", "red", "lime"], n=[5, 10, 15, 20])
    p = ggplot(df, @aes(x, y, color = z)) + geom_point()

    # default palettes
    @test look(scale_color_continuous(), [0, 1]) == [viridis(0.0), viridis(1.0)]
    @test look(scale_colour_discrete(), ["a", "b"]) == TidierPlots._default_discrete_colors[1:2]
    @test look(scale_colour_binned(), [0, 1]) == [viridis(0.0), viridis(1.0)]
    @test allunique(look(scale_color_discrete(), string.('a':'t')))

    # hues and greys
    @test look(scale_color_hue(), ["a", "b", "c"]) ≈ parse.(RGB, ["#F8766D", "#00BA38", "#619CFF"]) atol = 0.02
    @test look(scale_color_grey(), ["a", "b"]) == [RGB(0.2, 0.2, 0.2), RGB(0.8, 0.8, 0.8)]
    @test look(scale_color_grey(start=1, stop=0), ["a"]) == [RGB(1, 1, 1)]

    # parts of viridis
    @test look(scale_color_viridis_c(direction=-1), [0, 1]) == [viridis(1.0), viridis(0.0)]
    @test look(scale_color_viridis_c(range=(0.5, 1)), [0, 1])[1] ≈ RGBA(viridis(0.5))
    @test alpha.(look(scale_color_viridis_d(alpha=0.5), ["a", "b"])) == [0.5, 0.5]
    @test scale_color_viridis_c(option="A").palette[:color]([0, 1]) == scale_color_viridis_c(option="magma").palette[:color]([0, 1])
    @test_throws ArgumentError scale_color_viridis_c(option="nope")
    @test_throws ArgumentError scale_color_viridis_c(range=(0, 2))
    @test alpha.(drawn(p + scale_color_viridis_c(alpha=0.5)).kwargs[:color]) == fill(0.5f0, 4)

    # bins
    steps = look(scale_color_steps(low="black", high="white", breaks=[1, 5]), [0, 1, 2, 5, 6, 10])
    @test steps == [RGB(v, v, v) for v in (0, 0, 0.5, 0.5, 1, 1)]
    @test look(scale_color_steps2(breaks=[-1, 1]), [-3, 0, 3])[2] ≈ RGB(1, 1, 1)
    @test length(unique(look(scale_color_viridis_b(), 0:100))) == 4
    for s in (scale_color_steps(), scale_color_stepsn(colors=["red", "white", "blue"]), scale_color_fermenter(),
        scale_color_viridis_b(), scale_color_binned())
        @test plot_will_render(p + s)
        @test guide(p + s)[:ticks][1] == [0, 2.5, 5, 7.5, 10]
    end

    # breaks, labels and transformations
    @test guide(p + scale_color_viridis_c(breaks=[0, 5], labels=["low", "mid"]))[:ticks] == ([0, 5], ["low", "mid"])
    @test guide(p + scale_color_viridis_c(labels=label_percent()))[:ticks][2][2] == label_percent()([2.5])[1]
    @test guide(p + scale_color_viridis_c(n_breaks=2))[:ticks][1] in ([0, 10], [0, 5, 10])
    @test look(scale_color_viridis_c(transform="log10"), [1, 10, 100])[2] ≈ viridis(0.5)
    @test look(scale_color_viridis_c(limits=(0, 1), oob="censor"), [0, 2])[2] == RGB(0.5, 0.5, 0.5)
    @test_throws ArgumentError scale_color_viridis_c(oob="keep")
    q = ggplot(df, @aes(x, y, color = n)) + geom_point() + scale_color_viridis_c(transform="log10")
    @test guide(q)[:scale] == log10
    @test plot_will_render(q)
    # numbers in a legend
    keys = only(guide(p + scale_color_viridis_c(guide="legend"))[:entrygroups])[2]
    @test [e.label[] for e in keys] == ["0", "1", "2", "10"]

    # identity
    i = ggplot(df, @aes(x, y, color = g, size = n)) + geom_point() + scale_color_identity() + scale_size_identity()
    @test RGB.(drawn(i).kwargs[:color]) == parse.(RGB, df.g)
    @test drawn(i).kwargs[:markersize] == df.n
    @test length(TidierPlots.as_GridLayout(i).content) == 1
end
