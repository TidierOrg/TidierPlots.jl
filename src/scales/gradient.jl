# colour scales that are built from a few colors, or from a well known set of palettes

function _palette_scale(scale, type, names; palette, known=Symbol[], midpoint=nothing, spread=nothing, kwargs...)
    length(names) > 1 && throw(ArgumentError("Only the name of a scale can be given without a keyword."))
    check_scale_args("The $scale scale", keys(kwargs), [known_options(type); known])
    kwargs = Dict{Symbol,Any}(k => v for (k, v) in kwargs)
    options = Dict{Symbol,Any}(:scale => scale, :type => type, :palette => palette, kwargs...)
    isempty(names) || (options[:name] = only(names))
    isnothing(midpoint) || (options[:midpoint] = midpoint)
    isnothing(spread) || (options[:spread] = spread)
    return aesthetic_scale(options)
end

_continuous_palette(scale, names=(); kwargs...) = _palette_scale(scale, "continuous", names; kwargs...)
_binned_palette(scale, names=(); kwargs...) = _palette_scale(scale, "binned", names; kwargs...)
_discrete_palette(scale, names=(); kwargs...) = _palette_scale(scale, "discrete", names; kwargs...)

# the largest version of a ColorBrewer palette, e.g. "Set1" => Set1_9
function brewer_palette(name)
    sizes = [n for n in 3:12 if haskey(ColorSchemes.colorschemes, Symbol(name, "_", n))]
    isempty(sizes) && throw(ArgumentError("There is no ColorBrewer palette called \"$name\"."))
    return ColorSchemes.colorschemes[Symbol(name, "_", last(sizes))]
end

const _qualitative = ["Accent", "Dark2", "Paired", "Pastel1", "Pastel2", "Set1", "Set2", "Set3"]

_brewer(scale, names=(); palette="Blues", direction=1, kwargs...) =
    let scheme = brewer_palette(palette)
        _discrete_palette(scale, names;
            palette=direction < 0 ? reverse(scheme) : scheme,
            spread=!(string(palette) in _qualitative), kwargs...)
    end

_distiller(scale, type, names=(); palette="Blues", direction=-1, kwargs...) =
    let scheme = brewer_palette(palette)
        _palette_scale(scale, type, names; palette=direction < 0 ? reverse(scheme) : scheme, kwargs...)
    end

# ggplot2 also accepts letters for these palettes
const _viridis_letters = Dict("A" => "magma", "B" => "inferno", "C" => "plasma", "D" => "viridis",
    "E" => "cividis", "F" => "rocket", "G" => "mako", "H" => "turbo")

function _viridis(scale, type, names; option="viridis", kwargs...)
    palette = Symbol(get(_viridis_letters, string(option), string(option)))
    haskey(ColorSchemes.colorschemes, palette) || throw(ArgumentError("There is no palette called \"$option\"."))
    spread = type == "discrete" ? true : nothing
    return _palette_scale(scale, type, names; palette=palette, spread=spread, known=[:direction, :range, :alpha], kwargs...)
end

for (name, scale) in (("color", "color"), ("colour", "color"), ("fill", "fill"))
    f(s) = Symbol("scale_", name, "_", s)
    for (gradient, type) in (("gradient", "continuous"), ("steps", "binned"))
        @eval begin
            $(f(gradient))(names...; low="#132B43", high="#56B1F7", kwargs...) =
                _palette_scale($scale, $type, names; palette=[low, high], kwargs...)
            $(f(gradient * "2"))(names...; low="#832424", mid="white", high="#3A3A98", midpoint=0, kwargs...) =
                _palette_scale($scale, $type, names; palette=[low, mid, high], midpoint=midpoint, kwargs...)
            $(f(gradient * "n"))(names...; colors=nothing, colours=colors, kwargs...) =
                _palette_scale($scale, $type, names; palette=colours, kwargs...)
        end
    end
    for (letter, type) in (("c", "continuous"), ("d", "discrete"), ("b", "binned"))
        @eval $(f("viridis_" * letter))(names...; kwargs...) = _viridis($scale, $type, names; kwargs...)
    end
    @eval begin
        $(f("brewer"))(names...; kwargs...) = _brewer($scale, names; kwargs...)
        $(f("distiller"))(names...; kwargs...) = _distiller($scale, "continuous", names; kwargs...)
        $(f("fermenter"))(names...; kwargs...) = _distiller($scale, "binned", names; kwargs...)
        $(f("hue"))(names...; h=(15, 375), c=100, l=65, direction=1, kwargs...) =
            _discrete_palette($scale, names; palette=n -> hue_colors(n; h, c, l, direction), kwargs...)
        $(f("grey"))(names...; start=0.2, stop=0.8, kwargs...) =
            _discrete_palette($scale, names; palette=n -> grey_colors(n; start, stop), kwargs...)
        $(f("gray")) = $(f("grey"))
    end
end

const _palette_scale_names = ("gradient", "gradient2", "gradientn", "steps", "steps2", "stepsn", "viridis_c",
    "viridis_d", "viridis_b", "brewer", "distiller", "fermenter", "hue", "grey")

for name in ("color", "colour", "fill"), s in _palette_scale_names
    f = Symbol("scale_", name, "_", s)
    @eval begin
        $f(plot::GGPlot, names...; kwargs...) = plot + $f(names...; kwargs...)
        export $f
    end
end

export scale_color_gray, scale_colour_gray, scale_fill_gray

"""
    scale_color_gradient(; low = "#132B43", high = "#56B1F7", name, limits, breaks, labels, ...)
    scale_color_gradient2(; low, mid, high, midpoint = 0, ...)
    scale_color_gradientn(; colors, ...)
    scale_color_steps(; low = "#132B43", high = "#56B1F7", breaks, n_breaks = 5, ...)
    scale_color_steps2(; low, mid, high, midpoint = 0, ...)
    scale_color_stepsn(; colors, ...)

Color scales for numbers, made from two colors, three colors that diverge from a `midpoint`, or any number of
colors. The `steps` versions divide the numbers into bins that each have one color. There are versions for
`colour` and `fill`.

# Arguments

- `name`: the title of the colorbar
- `limits`: the numbers that have the first and the last color. `nothing` stands for the end of the data
- `breaks`, `n_breaks`: the numbers that are shown, or about how many. For `steps`, these are also the ends of the bins
- `labels`: how these numbers are written: a vector, a `Dict`, or a function such as [`label_percent`](@ref)`()`
- `transform`: a function such as `log10`, or its name
- `oob`: "squish" gives numbers outside of the limits the nearest color, and "censor" makes them missing values
- `na_value`: the color of missing values
- `guide`: "colorbar", "legend" or "none"
"""
scale_color_gradient, scale_color_gradient2, scale_color_gradientn, scale_color_steps, scale_color_steps2, scale_color_stepsn

"""
    scale_color_viridis_c(; option = "viridis", direction = 1, range = (0, 1), alpha = 1, name, limits, ...)
    scale_color_viridis_d(; ...)
    scale_color_viridis_b(; ...)

Viridis scales for numbers (`_c`), categories (`_d`) and bins (`_b`). `option` can be "viridis", "magma", "inferno",
"plasma", "cividis", "rocket", "mako" or "turbo". `direction = -1` reverses the colors, `range` chooses a part of
the palette (`begin` and `end` in ggplot2, which are reserved words in Julia), and `alpha` makes the colors
transparent. The other arguments are those of [`scale_color_gradient`](@ref), or [`scale_color_manual`](@ref) for
categories. There are versions for `colour` and `fill`.
"""
scale_color_viridis_c, scale_color_viridis_d, scale_color_viridis_b, scale_fill_viridis_c, scale_fill_viridis_d, scale_fill_viridis_b

"""
    scale_color_brewer(; palette = "Blues", direction = 1, name, ...)
    scale_color_distiller(; palette = "Blues", direction = -1, name, limits, ...)
    scale_color_fermenter(; palette = "Blues", direction = -1, name, limits, ...)

ColorBrewer scales for categories (`brewer`), numbers (`distiller`) and bins (`fermenter`). There are versions for
`colour` and `fill`.
"""
scale_color_brewer, scale_color_distiller, scale_color_fermenter

"""
    scale_color_hue(; h = (15, 375), c = 100, l = 65, direction = 1, name, ...)
    scale_color_grey(; start = 0.2, stop = 0.8, name, ...)

Scales for categories with evenly spaced hues, or shades of grey. There are versions for `colour` and `fill`.
"""
scale_color_hue, scale_color_grey

@testitem "gradient scales" setup=[TidierPlotsSetup] begin
    look(s, v; k=:color) = s.palette[k](v)
    g = scale_color_gradient(low="#000000", high="#ffffff")
    @test look(g, [0, 5, 10]) ≈ [RGB(0, 0, 0), RGB(0.5, 0.5, 0.5), RGB(1, 1, 1)]
    # the full range of colors is used even when the data starts far from zero
    @test look(g, [100, 110])[1] == RGB(0, 0, 0)
    @test look(scale_color_gradient(low="#000000", high="#ffffff", limits=(0, 20)), [0, 10])[2] ≈ RGB(0.5, 0.5, 0.5)

    d = scale_fill_gradient2(low="red", mid="white", high="blue", midpoint=1)
    @test look(d, [0.0, 1.0, 3.0]; k=:fill)[2] == RGB(1, 1, 1)

    @test length(look(scale_color_brewer(palette="Set1"), ["a", "b"])) == 2
    @test look(scale_color_brewer(palette="Set1"), ["a"])[1] == ColorSchemes.colorschemes[:Set1_9][1]
    v = look(scale_color_viridis_d(), ["a", "b", "c"])
    @test v[3] ≈ get(ColorSchemes.colorschemes[:viridis], 1.0)
    @test_throws ArgumentError scale_color_brewer(palette="nope")

    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = body_mass_g)) + geom_point()
    for s in (g, scale_color_distiller(palette="RdBu"), scale_color_viridis_c(option="magma"),
        scale_color_gradientn(colors=["red", "green", "blue"]))
        @test plot_will_render(p + s)
    end
end
