# colour scales that are built from a few colors, or from a well known set of palettes

_scale_options(names) = (length(names) > 1 && throw(ArgumentError("Only the name of a scale can be given without a keyword."));
    isempty(names) ? (;) : (; name=only(names)))

function _palette_scale(scale, type, names; palette, midpoint=nothing, spread=nothing, kwargs...)
    check_scale_args("The $scale scale", keys(kwargs), _guide_scale_options)
    options = Dict{Symbol,Any}(:scale => scale, :type => type, :values => [], :palette => palette, kwargs..., pairs(_scale_options(names))...)
    isnothing(midpoint) || (options[:midpoint] = midpoint)
    isnothing(spread) || (options[:spread] = spread)
    return color_scale_to_ggoptions(options)
end

_continuous_palette(scale, names=(); kwargs...) = _palette_scale(scale, "continuous", names; kwargs...)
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

_distiller(scale, names=(); palette="Blues", direction=-1, kwargs...) =
    let scheme = brewer_palette(palette)
        _continuous_palette(scale, names; palette=direction < 0 ? reverse(scheme) : scheme, kwargs...)
    end

for (name, scale) in (("color", "color"), ("colour", "color"), ("fill", "fill"))
    f(s) = Symbol("scale_", name, "_", s)
    @eval begin
        $(f("gradient"))(names...; low="#132B43", high="#56B1F7", kwargs...) =
            _continuous_palette($scale, names; palette=[low, high], kwargs...)
        $(f("gradient2"))(names...; low="#832424", mid="white", high="#3A3A98", midpoint=0, kwargs...) =
            _continuous_palette($scale, names; palette=[low, mid, high], midpoint=midpoint, kwargs...)
        $(f("gradientn"))(names...; colors=nothing, colours=colors, kwargs...) =
            _continuous_palette($scale, names; palette=colours, kwargs...)
        $(f("viridis_c"))(names...; option="viridis", kwargs...) =
            _continuous_palette($scale, names; palette=Symbol(option), kwargs...)
        $(f("viridis_d"))(names...; option="viridis", kwargs...) =
            _discrete_palette($scale, names; palette=Symbol(option), spread=true, kwargs...)
        $(f("brewer"))(names...; kwargs...) = _brewer($scale, names; kwargs...)
        $(f("distiller"))(names...; kwargs...) = _distiller($scale, names; kwargs...)
        export $(f("gradient")), $(f("gradient2")), $(f("gradientn")), $(f("viridis_c")),
            $(f("viridis_d")), $(f("brewer")), $(f("distiller"))
    end
end

for name in ("color", "colour", "fill"), s in ("gradient", "gradient2", "gradientn", "viridis_c", "viridis_d", "brewer", "distiller")
    f = Symbol("scale_", name, "_", s)
    @eval $f(plot::GGPlot, names...; kwargs...) = plot + $f(names...; kwargs...)
end

"""
    scale_color_gradient(; low = "#132B43", high = "#56B1F7", name, limits)
    scale_color_gradient2(; low, mid, high, midpoint = 0, name, limits)
    scale_color_gradientn(; colors, name, limits)

Continuous color scales made from two colors, three colors that diverge from a `midpoint`, or
any number of colors. `scale_fill_*` versions are available for `fill`.
"""
scale_color_gradient, scale_color_gradient2, scale_color_gradientn

"""
    scale_color_viridis_c(; option = "viridis", name, limits)
    scale_color_viridis_d(; option = "viridis", name)

Continuous and discrete viridis scales. `option` can be "viridis", "magma", "inferno",
"plasma" or "cividis". `scale_fill_*` versions are available for `fill`.
"""
scale_color_viridis_c, scale_color_viridis_d, scale_fill_viridis_c, scale_fill_viridis_d

"""
    scale_color_brewer(; palette = "Blues", direction = 1, name)
    scale_color_distiller(; palette = "Blues", direction = -1, name, limits)

ColorBrewer scales for discrete (`brewer`) and continuous (`distiller`) data. `scale_fill_*`
versions are available for `fill`.
"""
scale_color_brewer, scale_color_distiller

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
