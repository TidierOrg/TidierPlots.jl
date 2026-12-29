"""
Sets which scales will get legends or colorbars. Use the name of the scale and either the string "legend" or "colorbar" to add a guide.
"""
function guides(args...; kwargs...)
    return AxisOptions(
        Dict{Symbol,Any}(),
        Dict(),
        Dict(k => Dict{Symbol,Any}(:guide => Symbol(v)) for (k, v) in Dict(kwargs))
    )
end

# one key of a legend: how `value` of an aesthetic looks in one geom
struct LegendEntry
    title::String
    label::String
    order::Any
    layer::Int
    element::Any
    options::Dict{Symbol,Any}
end

# legends and colorbars collected from every geom while a plot is drawn
struct Guides
    entries::Vector{LegendEntry}
    colorbars::Dict{String,Dict{Symbol,Any}}
end

Guides() = Guides(LegendEntry[], Dict{String,Dict{Symbol,Any}}())

# whole numbers are written without decimals
_legend_label(x) = string(x)
function _legend_label(x::AbstractFloat)
    x = isinteger(x) ? x : round(x; sigdigits=4)
    return isinteger(x) && abs(x) < 1e15 ? string(Int(x)) : string(x)
end

const _color_aes = [:color, :strokecolor, :text_color, :background_color]

"""
    add_guide!(guides, options, geom_name, layer, a, original, drawn, constants)

Add the legend keys or the colorbar for one aesthetic of one geom.

`options` are the `legend_options` for the aesthetic `a` (a Makie name). `original` holds the
values in the data and `drawn` what they were turned into by the scale. `constants` are the
arguments of the geom, so that a legend for size can use the color of the points it describes.
"""
function add_guide!(guides::Guides, options::Dict, geom_name, layer, a, original, drawn, constants)
    haskey(_legend_geom_elements, geom_name) || return guides
    haskey(_legend_geom_symbols, geom_name) || return guides

    guide = Symbol(get(options, :guide, :auto))
    guide == :auto &&
        (guide = get(options, :type, "") in ("continuous", "binned") ? :colorbar : :legend)
    title = string(get(options, :name, a))

    if guide == :colorbar && a in _color_aes
        lo, hi = extrema(skipmissing(original))
        haskey(options, :limits) && !isnothing(options[:limits]) && ((lo, hi) = options[:limits])
        bar = get(guides.colorbars, title, nothing)
        if !isnothing(bar)
            lo, hi = min(lo, bar[:limits][1]), max(hi, bar[:limits][2])
        end
        lo == hi && (hi = lo + (lo == 0 ? 1 : abs(lo) * 0.1))
        colormap = if get(options, :type, "") == "binned"
            cgrad(to_colorscheme(options[:palette]), 5, categorical=true)
        else
            lookup = get(options, :lookup, _default_continuous_palette)
            RGB.(lookup(collect(range(lo, hi; length=64))))
        end
        guides.colorbars[title] = Dict{Symbol,Any}(:colormap => colormap, :limits => (lo, hi))
    elseif guide == :legend
        element = _legend_geom_elements[geom_name]
        base = Dict{Symbol,Any}(_legend_geom_symbols[geom_name])
        base[:color] = RGB(0, 0, 0)
        for k in (:color, :marker, :linestyle)
            haskey(constants, k) && !(constants[k] isa AbstractVector) && (base[k] = constants[k])
        end

        if a in (:markersize, :alpha, :linewidth) && nonmissingtype(eltype(original)) <: Number
            q = [0, 0.25, 0.5, 0.75, 1]
            labels, values = quantile(original, q), quantile(drawn, q)
        else
            first_seen = unique(i -> original[i], eachindex(original))
            labels, values = original[first_seen], drawn[first_seen]
        end
        for (label, value) in zip(labels, values)
            options = copy(base)
            # outlines have no swatch of their own
            options[a in _color_aes ? :color : a] = value
            push!(guides.entries, LegendEntry(title, _legend_label(label), label, layer, element, options))
        end
    end
    return guides
end

"""
Internal function. Adds a colorbar for the `z` values of a heatmap, and sets the colors of the heatmap
to match it. All facets share the same range of colors. The colors can be set with the `colormap` of
the geom, or with a continuous fill or color scale.
"""
function add_heatmap_guide!(guides::Guides, args::Dict, legend_options::Dict, title, geom_name, layer, z)
    values = filter(isfinite, collect(skipmissing(z)))
    isempty(values) && return guides

    options = Dict{Symbol,Any}(:name => title, :type => "continuous", :guide => :colorbar)
    for k in (:color, :fill, :z)
        found = get(legend_options, k, Dict{Symbol,Any}())
        get(found, :type, "continuous") in ("continuous", "binned") && merge!(options, found)
    end
    # there are no keys for the values of a heatmap
    Symbol(options[:guide]) in (:auto, :legend) && (options[:guide] = :colorbar)

    limits = something(get(args, :colorrange, nothing), get(options, :limits, nothing), extrema(values))
    options[:limits] = Tuple(limits)
    if haskey(args, :colormap) || !haskey(options, :lookup)
        colors = ColorScheme(RGB.(Makie.to_colormap(get(args, :colormap, :viridis))))
        options[:lookup] = v -> get(colors, rescale(v))
        options[:type] = "continuous"
    else
        args[:colormap] = options[:type] == "binned" ? cgrad(to_colorscheme(options[:palette]), 5, categorical=true) :
                          RGB.(options[:lookup](collect(range(limits...; length=256))))
    end
    first(limits) < last(limits) && (args[:colorrange] = Tuple(limits))

    add_guide!(guides, options, geom_name, layer, :color, values, values, args)
    bar = get(guides.colorbars, string(options[:name]), nothing)
    !isnothing(bar) && haskey(args, :colorscale) && (bar[:scale] = args[:colorscale])
    return guides
end

# titles in the order they were found, each with its labels and the elements drawn for them
function legend_groups(guides::Guides)
    groups = []
    for title in unique(e.title for e in guides.entries)
        entries = [e for e in guides.entries if e.title == title]
        order = Dict(e.label => e.order for e in entries)
        labels = collect(keys(order))
        sort!(labels; by=l -> order[l] isa Number ? (0, Float64(order[l]), l) :
                              order[l] isa CategoricalValue ? (1, Float64(levelcode(order[l])), l) : (2, 0.0, l))
        elements = map(labels) do label
            # aesthetics of the same geom share one key, and different geoms are drawn together
            found = []
            for layer in unique(e.layer for e in entries if e.label == label)
                es = [e for e in entries if e.label == label && e.layer == layer]
                options = copy(first(es).options)
                defaults = _legend_geom_symbols
                for e in es[2:end], (k, v) in e.options
                    k == :color && v == RGB(0, 0, 0) && continue
                    k in (:marker, :markersize, :linestyle) && v in (:circle, 12, nothing) && continue
                    options[k] = v
                end
                push!(found, first(es).element(; options...))
            end
            unique!(e -> (typeof(e), string(e.attributes)), found)
            length(found) == 1 ? only(found) : [found...]
        end
        push!(groups, (title, labels, elements))
    end
    return groups
end

# the legends and colorbars as one layout, or `nothing` if there are none
function guides_layout(guides::Guides, position::Symbol)
    horizontal = position in (:top, :bottom)
    parts = []
    groups = legend_groups(guides)
    if !isempty(groups)
        look = horizontal ? (; orientation=:horizontal, titleposition=:left, tellheight=true, tellwidth=false) : (;)
        push!(parts, Makie.SpecApi.Legend(
            [g[3] for g in groups], [g[2] for g in groups], [g[1] for g in groups]; look...))
    end
    for title in sort(collect(keys(guides.colorbars)))
        look = horizontal ? (; vertical=false, flipaxis=false, tellwidth=false, width=200) : (;)
        push!(parts, Makie.SpecApi.Colorbar(; guides.colorbars[title]..., label=title, look...))
    end
    isempty(parts) && return nothing
    # long legends leave no room for a colorbar below them
    side_by_side = horizontal || (length(parts) > 1 && sum(length(g[2]) + 1 for g in groups; init=0) > 7)
    return Makie.SpecApi.GridLayout(
        [(side_by_side ? (1, i) : (i, 1)) => part for (i, part) in enumerate(parts)])
end

@testitem "legend operations" setup=[TidierPlotsSetup] begin
    g = ggplot() + guides(color="legend")

    @test g.axis_options.legend_options[:color][:guide] == :legend

    g2 = ggplot() +
         scale_color_discrete(palette=:julia) +
         guides(color="legend")

    @test g2.axis_options.legend_options[:color][:guide] == :legend
    @test g2.axis_options.legend_options[:color][:type] == "discrete"
    @test g2.axis_options.legend_options[:color][:palette] == :julia

    p1 = ggplot(penguins) +
         geom_point(
             aes(x=:bill_length_mm, y=:bill_depth_mm, color=:sex)
         ) +
         scale_color_discrete(palette=:julia) +
         guides(color="auto")

    p2 = ggplot(penguins) +
         geom_point(
             aes(x=:bill_length_mm, y=:bill_depth_mm, color=:sex)
         ) +
         scale_color_discrete(palette=:julia) +
         guides(color="legend")

    @test plot_images_equal(p1, p2)

    p1 = ggplot(penguins) +
         geom_point(
             aes(x=:bill_length_mm, y=:bill_depth_mm, color=:bill_depth_mm)
         ) +
         scale_color_continuous(palette=:julia) +
         guides(color="auto")

    p2 = ggplot(penguins) +
         geom_point(
             aes(x=:bill_length_mm, y=:bill_depth_mm, color=:bill_depth_mm)
         ) +
         scale_color_continuous(palette=:julia) +
         guides(color="colorbar")

    @test plot_images_equal(p1, p2)

end

@testitem "legends describe the data" setup=[TidierPlotsSetup] begin
    grid(p) = TidierPlots.as_GridLayout(p)
    legend(p) = grid(p).content[2][2].content[1][2].kwargs[:entrygroups]
    titles(p) = [g[1] for g in legend(p)]
    labels(p) = [[e.label[] for e in g[2]] for g in legend(p)]
    base = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))

    # color and shape from the same column make one legend, named after the column
    p = base + geom_point(@aes(color = species, shape = species))
    @test titles(p) == ["species"]
    @test labels(p) == [["Adelie", "Chinstrap", "Gentoo"]]

    # a layer with a fixed color does not add to the legend, or break the scale
    p2 = p + geom_smooth(method="lm", color="black") + scale_color_manual(values=["red", "green", "blue"])
    @test labels(p2) == [["Adelie", "Chinstrap", "Gentoo"]]
    @test plot_will_render(p2)
    @test plot_will_render(base + geom_point(@aes(color = body_mass_g)) + geom_line() + scale_color_viridis_c())

    # fill has its own scale and legend
    bars = ggplot(penguins, @aes(x = species, fill = sex)) + geom_bar()
    @test titles(bars) == ["sex"]
    @test titles(bars + scale_fill_manual(values=["red", "blue"], name="Sex")) == ["Sex"]
    @test titles(bars + labs(fill="Sex")) == ["Sex"]
    @test !plot_images_equal(bars, bars + scale_fill_manual(values=["white", "black"]))
    @test plot_images_equal(bars + guides(fill="none"), bars + guides(color="none"))

    # a legend and a colorbar can be shown together
    both = grid(base + geom_point(@aes(color = body_mass_g, shape = species)))
    @test length(both.content[2][2].content) == 2

    for side in ("top", "bottom", "left", "none")
        @test plot_will_render(p + TidierPlots.theme(legend_position=side))
    end
    @test length(grid(p + TidierPlots.theme(legend_position="none")).content) == 1
end


@testitem "labels of numbers in legends" begin
    @test TidierPlots._legend_label.([2, 2.0, 2.25, 4726.25]) == ["2", "2", "2.25", "4726"]
end
