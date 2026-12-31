# a palette can be named, given as a ColorScheme, or given as a list of colors
to_colorscheme(::Any) = nothing
to_colorscheme(p::Symbol) = ColorSchemes.colorschemes[p]
to_colorscheme(p::AbstractString) = ColorSchemes.colorschemes[Symbol(p)]
to_colorscheme(p::ColorScheme) = p
to_colorscheme(p::AbstractVector{<:Union{AbstractString,Symbol,Colorant}}) = ColorScheme(to_colors(p))

to_colors(v) = [x isa Colorant ? RGB(x) : RGB(parse(Colors.RGBA, x)) for x in v]

# the results of a function can be names of colors
named_colors(f) = function (v)
    found = f(v)
    return found isa AbstractVector{<:AbstractString} ? to_colors(found) : found
end

# positions of the values between the limits, from 0 to 1. A single value has no range to be
# compared to, so it is placed relative to zero
function rescale(input, limits=nothing)
    lo, hi = isnothing(limits) ? extrema(input) : limits
    lo == hi && return input ./ (hi == 0 ? one(hi) : hi)
    return (input .- lo) ./ (hi - lo)
end

const _default_discrete_colors = [
    RGB(0 / 255, 114 / 255, 178 / 255), # blue
    RGB(230 / 255, 159 / 255, 0 / 255), # orange
    RGB(0 / 255, 158 / 255, 115 / 255), # green
    RGB(204 / 255, 121 / 255, 167 / 255), # reddish purple
    RGB(86 / 255, 180 / 255, 233 / 255), # sky blue
    RGB(213 / 255, 94 / 255, 0 / 255), # vermillion
    RGB(240 / 255, 228 / 255, 66 / 255), # yellow
]

# the palette of a scale. An empty list of values stands for the default one
function scale_palette(options::Dict)
    haskey(options, :palette) && return options[:palette]
    haskey(options, :values) || return nothing
    isempty(options[:values]) || return options[:values][1]
    return get(options, :type, "") == "discrete" ? _default_discrete_colors : :viridis
end

# evenly spaced hues, as the default colors of ggplot2
function hue_colors(n; h=(15, 375), c=100, l=65, direction=1)
    from, to = h
    # a full circle ends where it starts
    (to - from) % 360 == 0 && (to -= 360 / n)
    hues = n == 1 ? [from] : collect(range(from, to; length=n))
    direction < 0 && reverse!(hues)
    return [RGB(convert(RGB, LCHuv(l, c, mod(x, 360)))) for x in hues]
end

grey_colors(n; start=0.2, stop=0.8) = [RGB(g, g, g) for g in (n == 1 ? [start] : range(start, stop; length=n))]

# the colors for positions from 0 to 1, and for a number of categories
function color_functions(options::Dict)
    palette = scale_palette(options)
    # a palette can be a function that makes a number of colors
    palette isa Function && return nothing, n -> palette(n)
    scheme = to_colorscheme(palette)
    isnothing(scheme) && throw(ArgumentError(
        "Palette should be a String, a Symbol, or a ColorScheme, not a $(typeof(palette))"))

    get(options, :direction, 1) < 0 && (scheme = reverse(scheme))
    if haskey(options, :range) || haskey(options, :alpha)
        from, to = get(options, :range, (0, 1))
        0 <= min(from, to) && max(from, to) <= 1 || throw(ArgumentError("The range of a palette should be between 0 and 1."))
        scheme = ColorScheme([RGBA(get(scheme, t), get(options, :alpha, 1)) for t in range(from, to; length=256)])
    end

    # there are not enough colors for many categories
    many_hues = palette === _default_discrete_colors

    # with `spread`, the levels are spaced evenly over the whole palette
    function pick(n)
        many_hues && n > length(scheme) && return hue_colors(n)
        get(options, :spread, false) || return [scheme[mod1(i, length(scheme))] for i in 1:n]
        return [get(scheme, n == 1 ? 0.5 : (i - 1) / (n - 1)) for i in 1:n]
    end
    return (t -> get(scheme, t)), pick
end

make_color_lookup(type) = options::Dict -> build_lookup(merge(options, Dict(:type => type, :scale => "color")))
const make_color_lookup_manual = make_color_lookup("manual")
const make_color_lookup_discrete = make_color_lookup("discrete")
const make_color_lookup_continuous = make_color_lookup("continuous")
const make_color_lookup_binned = make_color_lookup("binned")

const _default_discrete_palette = make_color_lookup_discrete(Dict(:values => []))
const _default_continuous_palette = make_color_lookup_continuous(Dict(:values => []))

is_color(x) = x isa Colorant || try
    parse(Colors.Colorant, string(x))
    true
catch
    false
end
is_palette(x) = !(x isa Union{AbstractString,Symbol}) || haskey(ColorSchemes.colorschemes, Symbol(x))

# scale definitions

for name in ("color", "colour", "fill"), type in ("continuous", "discrete", "binned")
    scale = name == "fill" ? "fill" : "color"
    @eval $(Symbol("scale_", name, "_", type)) = aesthetic_scale_template($scale, $type; known=[:palette, :values], isvalue=is_palette)
end

@doc """
    scale_color_continuous(; palette = "viridis", name, limits, breaks, labels, trans, na_value, guide, ...)
    scale_color_binned(; palette = "viridis", n_breaks, breaks, ...)
    scale_fill_continuous(; ...), scale_fill_binned(; ...)

Choose the colors for numbers: a smooth gradient, or one color for each bin.

# Arguments

- `palette`: the name of a palette of [ColorSchemes.jl](https://juliagraphics.github.io/ColorSchemes.jl/stable/catalogue/), such as `"viridis"` or `:Blues`, a vector of colors, or a `ColorScheme`
- `name`: the title of the guide
- `limits`: the two values at the ends of the palette
- `breaks`, `labels`: the values that are shown in the guide, and text for them
- `trans`: a transformation, such as `"log10"`
- `na_value`: the color of missing values
- `guide`: `"colorbar"`, `"legend"`, `"none"`, or a guide such as [`guide_colorbar`](@ref)

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm, color = body_mass_g)) + geom_point();

p + scale_color_continuous(palette = "plasma")
p + scale_color_binned(palette = :Blues, breaks = [3500, 4500, 5500])
```
""" scale_color_continuous

@doc """
    scale_color_discrete(; palette, name, limits, breaks, labels, na_value, guide, ...)
    scale_fill_discrete(; ...)

Choose the colors for categories.

# Arguments

- `palette`: the name of a palette of [ColorSchemes.jl](https://juliagraphics.github.io/ColorSchemes.jl/stable/catalogue/), such as `"julia"`, a vector of colors, or a function that makes a number of colors. The
  default palette can be seen by people with color blindness. With more than seven categories, evenly spaced hues are used
- `name`: the title of the legend
- `breaks`, `labels`: the categories that are shown in the legend, and text for them
- `limits`: which categories have a color, and their order
- `na_value`: the color of missing values
- `guide`: `"legend"`, `"none"`, or [`guide_legend`](@ref)

Use [`scale_color_manual`](@ref) to choose each color.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm, color = species)) + geom_point();

p + scale_color_discrete(palette = "julia")
p + scale_color_discrete(name = "Kind", labels = ["A", "C", "G"])
```
""" scale_color_discrete

    @testitem "discrete color scale" setup=[TidierPlotsSetup] begin
        t = ggplot(penguins) +
            geom_point(aes(x=:bill_depth_mm, y=:bill_length_mm, color=:species)) +
            scale_color_discrete(palette="julia")

        colours = ColorSchemes.colorschemes[:julia]

        cat_array = CategoricalArray(penguins.species)

        l = Makie.SpecApi.Legend(
            [MarkerElement(color=colours[1], markersize=12, marker=:circle),
                MarkerElement(color=colours[2], markersize=12, marker=:circle),
                MarkerElement(color=colours[3], markersize=12, marker=:circle)],
            ["Adelie", "Chinstrap", "Gentoo"],
            "species")  # Legend title is now the column name

        m = Makie.plot(
            Makie.SpecApi.GridLayout(
                [Makie.SpecApi.Axis(
                    plots=[
                        Makie.PlotSpec(
                            :Scatter,
                            penguins.bill_depth_mm,
                            penguins.bill_length_mm;
                            color=(x -> colours[x]).(levelcode.(cat_array))
                        )
                    ]
                ) l]
            )
        )

        @test plot_images_equal(t, m)

        @test_throws MethodError md = TidierPlots.make_color_lookup_discrete()
        @test_throws ArgumentError md = TidierPlots.make_color_lookup_discrete(
            Dict(:wrongname => [1])
        )
        @test_throws ArgumentError md = TidierPlots.make_color_lookup_discrete(
            Dict(:palette => [1])
        )

        s = scale_color_discrete(palette="julia")
        @test s.palette[:color](1) == Colors.RGB{N0f8}(0.122, 0.514, 1.0)
        @test s.palette[:color](["a"])[1] == Colors.RGB{N0f8}(0.122, 0.514, 1.0)
        @test s.palette[:color](1.2) == Colors.RGB{N0f8}(0.122, 0.514, 1.0)
        @test s.palette[:color](CategoricalArray(["a"]))[1] ==
              Colors.RGB{N0f8}(0.122, 0.514, 1.0)
    end

    @testitem "manual color scale" setup=[TidierPlotsSetup] begin
        t = ggplot(penguins) +
            geom_point(aes(x=:bill_depth_mm, y=:bill_length_mm, color=:species)) +
            scale_color_manual("red", "white", "blue")

        colours = parse.(Colors.RGBA, ["red", "white", "blue"])

        cat_array = CategoricalArray(penguins.species)

        l = Makie.SpecApi.Legend(
            [MarkerElement(color=colours[1], markersize=12, marker=:circle),
                MarkerElement(color=colours[2], markersize=12, marker=:circle),
                MarkerElement(color=colours[3], markersize=12, marker=:circle)],
            ["Adelie", "Chinstrap", "Gentoo"],
            "species")  # Legend title is now the column name

        m = Makie.plot(
            Makie.SpecApi.GridLayout(
                [Makie.SpecApi.Axis(
                    plots=[
                        Makie.PlotSpec(
                            :Scatter,
                            penguins.bill_depth_mm,
                            penguins.bill_length_mm;
                            color=(x -> colours[x]).(levelcode.(cat_array))
                        )
                    ]
                ) l]
            )
        )

        @test plot_images_equal(t, m)

        ml = TidierPlots.make_color_lookup_manual(
            Dict(:values => [:red, :blue, :white])
        )

        @test all(ml([1.2, 1.8]) .== [Colors.RGBA(1.0, 0.0, 0.0, 1.0), Colors.RGBA(0.0, 0.0, 1.0, 1.0)])
    end

    @testitem "continuous color scale" setup=[TidierPlotsSetup] begin
        t = ggplot(penguins) +
            geom_point(aes(x=:bill_depth_mm, y=:bill_length_mm, color=:bill_depth_mm)) +
            scale_color_continuous(palette=:Purples_5)

        colours = get(ColorSchemes.colorschemes[:Purples_5],
            penguins.bill_depth_mm ./ maximum(penguins.bill_depth_mm))

        l = Makie.SpecApi.Colorbar(; colormap=:Purples_5,
            limits=(minimum(penguins.bill_depth_mm),
                maximum(penguins.bill_depth_mm)), label="bill_depth_mm")  # Colorbar label is now the column name

        m = Makie.plot(
            Makie.SpecApi.GridLayout(
                [Makie.SpecApi.Axis(
                    plots=[
                        Makie.PlotSpec(
                            :Scatter,
                            penguins.bill_depth_mm,
                            penguins.bill_length_mm;
                            color=colours
                        )
                    ]
                ) l]
            )
        )

        @test plot_images_equal(t, m)

        @test_throws MethodError md = TidierPlots.make_color_lookup_continuous()
        @test_throws ArgumentError md =
            TidierPlots.make_color_lookup_continuous(Dict(:palette => [1]))
        @test_throws ArgumentError md =
            TidierPlots.make_color_lookup_continuous(Dict(:wrongname => [1]))


        s = scale_color_continuous(palette="julia")
        @test s.palette[:color](1) == RGB{Float64}(
            0.5725490196078431,
            0.34901960784313724,
            0.6392156862745098)

        # Test that default continuous color shows a colorbar
        gg1 = ggplot(DataFrame(x=[1.0, 2.2], y=[1.1, 2.3])) +
              geom_point(aes(x=:x, y=:y, color=:x))

        # gg1 now shows a colorbar by default, so it should NOT equal gg2 with guides(none)
        gg2 = ggplot(DataFrame(x=[1.0, 2.2], y=[1.1, 2.3])) +
              geom_point(aes(x=:x, y=:y, color=:x)) + scale_colour_continuous(palette=:viridis) +
              guides(color="none")

        @test !plot_images_equal(gg1, gg2)  # They should NOT be equal now

        # Test that explicit guides(none) hides the colorbar
        gg3 = ggplot(DataFrame(x=[1.0, 2.2], y=[1.1, 2.3])) +
              geom_point(aes(x=:x, y=:y, color=:x)) + guides(color="none")

        @test plot_images_equal(gg2, gg3)  # Both should have no colorbar
    end

    @testitem "binned color scale" setup=[TidierPlotsSetup] begin
        t = ggplot(penguins) +
            geom_point(aes(x=:bill_depth_mm, y=:bill_length_mm, color=:bill_depth_mm)) +
            scale_color_binned(palette=:Purples_5)

        input = penguins.bill_depth_mm

        # the bins meet at round numbers
        colours = [searchsortedfirst([14, 16, 18, 20], v) for v in input]
        edges = [minimum(input), 14, 16, 18, 20, maximum(input)]

        l = Makie.SpecApi.Colorbar(;
            colormap=cgrad(:Purples_5, (edges .- edges[1]) ./ (edges[end] - edges[1]), categorical=true),
            ticks=[14, 16, 18, 20],
            limits=(minimum(penguins.bill_depth_mm),
                maximum(penguins.bill_depth_mm)), label="bill_depth_mm")  # Colorbar label is now the column name

        m = Makie.plot(
            Makie.SpecApi.GridLayout(
                [Makie.SpecApi.Axis(
                    plots=[
                        Makie.PlotSpec(
                            :Scatter,
                            penguins.bill_depth_mm,
                            penguins.bill_length_mm;
                            color=ColorSchemes.colorschemes[:Purples_5][colours]
                        )
                    ]
                ) l]
            )
        )

        @test plot_images_equal(t, m)

        @test_throws MethodError md = TidierPlots.make_color_lookup_binned()
        @test_throws ArgumentError md =
            TidierPlots.make_color_lookup_binned(Dict(:palette => [1]))
        @test_throws ArgumentError md =
            TidierPlots.make_color_lookup_binned(Dict(:wrongname => [1]))
    end

    @testitem "color_scale_to_ggoptions error handling" setup=[TidierPlotsSetup] begin
    @test_throws ArgumentError TidierPlots.aesthetic_scale(
        Dict(
            :type => "manual",
            :scale => "bad",
            :values => [:red, :blue]
        )
    )
end

@testitem "color_scale_to_ggoptions color interpretation" setup=[TidierPlotsSetup] begin
    tfill = TidierPlots.aesthetic_scale(
        Dict(
            :type => "manual",
            :scale => "fill",
            :values => [:red, :blue]
        )
    )
    @test tfill.palette[:fill]([1])[1] == Colors.RGBA(1.0, 0.0, 0.0, 1.0)
end
