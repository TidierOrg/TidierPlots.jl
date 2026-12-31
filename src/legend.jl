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
    options::Dict{String,Dict{Symbol,Any}} # the options of functions such as guide_legend, by title
    custom::Vector{Dict{Symbol,Any}}
end

Guides() = Guides(LegendEntry[], Dict{String,Dict{Symbol,Any}}(), Dict{String,Dict{Symbol,Any}}(), Dict{Symbol,Any}[])

# whole numbers are written without decimals
_legend_label(x) = string(x)
_legend_label(::Missing) = "NA"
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
function add_guide!(guides::Guides, options::Dict, geom_name, layer, a, original, drawn, constants; glyph=nothing)
    isnothing(glyph) && !(haskey(_legend_geom_elements, geom_name) && haskey(_legend_geom_symbols, geom_name)) && return guides

    continuous = get(options, :type, "") in ("continuous", "binned") && nonmissingtype(eltype(original)) <: Number
    guide = Symbol(get(options, :guide, :auto))
    guide == :auto && (guide = continuous && a in _color_aes ? :colorbar : :legend)
    title = string(something(get(options, :name, a), ""))
    look = get(options, :guide_options, Dict{Symbol,Any}())
    guide == :none || merge!(get!(guides.options, title, Dict{Symbol,Any}()), look)
    if guide in (:colorbar, :colorsteps) && !(a in _color_aes)
        guide = guide == :colorbar ? :none : :bins
    end
    # numbers that are shown as bins
    if guide in (:colorsteps, :bins) && continuous
        options = merge(options, Dict(:type => "binned"))
        if guide == :colorsteps
            smooth = options[:lookup]
            options[:lookup] = function (v)
                edges = scale_bins(options, (minimum(v), maximum(v)))
                bin(x) = clamp(searchsortedfirst(edges, x) - 1, 1, length(edges) - 1)
                middles = [(edges[bin(x)] + edges[bin(x)+1]) / 2 for x in v]
                return smooth(vcat(edges[1], edges[end], middles))[3:end]
            end
        end
    end

    if guide in (:colorbar, :colorsteps)
        lo, hi = minmax(numeric_limits(options, original)...)
        bar = get(guides.colorbars, title, nothing)
        if !isnothing(bar)
            lo, hi = min(lo, bar[:limits][1]), max(hi, bar[:limits][2])
        end
        lo == hi && (hi = lo + (lo == 0 ? 1 : abs(lo) * 0.1))
        f = scale_transformation(options)
        n = get(options, :type, "") == "binned" ? 512 : get(look, :nbin, 64)
        at = f === identity ? collect(range(lo, hi; length=n)) : Makie.inverse_transform(f).(range(f(lo), f(hi); length=n))
        lookup = get(options, :lookup, _default_continuous_palette)
        bar = guides.colorbars[title] = Dict{Symbol,Any}(:colormap => _opaque.(lookup(at)), :limits => (lo, hi))
        f === identity || (bar[:scale] = f)
        if get(options, :type, "") == "binned" || any(k -> haskey(options, k), (:breaks, :n_breaks, :labels, :dates))
            breaks = scale_breaks(options, (lo, hi))
            bar[:ticks] = (breaks, guide_labels(options, breaks))
        end
        if get(look, :reverse, false)
            breaks = haskey(bar, :ticks) ? first(bar[:ticks]) : scale_breaks(options, (lo, hi))
            delete!(bar, :scale)
            # a Colorbar can't be reversed, so its values are negative
            bar[:ticks] = (-f.(breaks), guide_labels(options, breaks))
            bar[:colormap] = reverse(bar[:colormap])
            bar[:limits] = (-f(hi), -f(lo))
        end
    elseif guide in (:legend, :bins)
        element = isnothing(glyph) ? _legend_geom_elements[geom_name] : key_glyph(glyph)
        base = isnothing(glyph) ? Dict{Symbol,Any}(_legend_geom_symbols[geom_name]) : Dict{Symbol,Any}()
        base[:color] = RGB(0, 0, 0)
        for k in (:color, :marker, :linestyle)
            haskey(constants, k) && !(constants[k] isa AbstractVector) && (base[k] = constants[k])
        end

        for (label, order, value) in (continuous ? continuous_keys : category_keys)(options, original, drawn)
            key = copy(base)
            # outlines have no swatch of their own
            key[a in _color_aes ? :color : a == :fontsize ? :markersize : a] = value
            push!(guides.entries, LegendEntry(title, label, order, layer, element, key))
        end
    end
    return guides
end

_opaque(c::Colorant) = c
_opaque(c) = Makie.to_color(c)

# the labels of values in a legend: a function, a Dict, or a vector with one label for each value
function guide_labels(options::Dict, values)
    labels = get(options, :labels, nothing)
    if haskey(options, :dates) && eltype(values) <: Number
        values = number_date.(values)
        labels = something(labels, date_labels)
        labels isa Union{AbstractString,DateFormat} && return format_date.(values, Ref(labels))
    end
    haskey(options, :labels) && isnothing(labels) && return fill("", length(values))
    isnothing(labels) && return String[_legend_label(v) for v in values]
    if labels isa Union{AbstractString,Function}
        return String[string(l) for l in (labels isa Function ? labels(collect(values)) : Makie.Format.format.(labels, values))]
    end
    if is_dict(labels)
        table = to_dict(labels)
        return String[string(get(table, scale_key(v), _legend_label(v))) for v in values]
    end
    length(labels) == length(values) || throw(ArgumentError(
        "There are $(length(labels)) labels for the $(length(values)) values in the legend: $(join(_legend_label.(values), ", "))"))
    return String.(string.(labels))
end

# the keys for numbers: a few round numbers, or all of them if there are only a few whole numbers
function continuous_keys(options::Dict, original, drawn)
    values = sort!(unique(filter(x -> !is_missing(x) && isfinite(x), collect(original))))
    isempty(values) && return []
    limits = minmax(numeric_limits(options, values)...)
    lookup = get(options, :lookup, identity)
    looked_up(v) = lookup(vcat(collect(Float64, limits), v))[3:end]
    if get(options, :type, "") == "binned"
        edges = scale_bins(options, limits)
        bins = collect(zip(edges[1:end-1], edges[2:end]))
        labels = guide_labels(delete!(copy(options), :labels), edges)
        middles = Float64[(a + b) / 2 for (a, b) in bins]
        return collect(zip(["$(labels[i]) – $(labels[i+1])" for i in eachindex(bins)], middles, looked_up(middles)))
    end
    few = length(values) <= 5 && all(isinteger, values) && !any(k -> haskey(options, k), (:breaks, :n_breaks, :dates))
    breaks = few ? Float64.(values) : scale_breaks(options, limits)
    return collect(zip(guide_labels(options, breaks), breaks, looked_up(breaks)))
end

# the keys for categories. `breaks` chooses which ones are shown
function category_keys(options::Dict, original, drawn)
    first_seen = unique(i -> original[i], eachindex(original))
    found = Dict(scale_key(original[i]) => (original[i], drawn[i]) for i in first_seen)
    chosen = get(options, :breaks, nothing)
    haskey(options, :breaks) && isnothing(chosen) && return []
    listed = something(chosen, get(options, :limits, nothing), Some(nothing))
    if isnothing(listed)
        categories = levels(as_categories(original))
        shown = [scale_key(l) for l in categories if haskey(found, scale_key(l))]
        orders = Any[first(found[k]) for k in shown]
        given = first.(getindex.(Ref(found), shown))
    else
        listed = collect(listed)
        shown = scale_key.(listed)
        orders = collect(Any, eachindex(shown))
        given = listed
    end
    labels = guide_labels(options, given)
    keys = Any[(labels[i], orders[i], last(found[k])) for (i, k) in enumerate(shown) if haskey(found, k)]
    # missing values, and values that are not part of the scale, come last
    haskey(found, "NA") && !("NA" in shown) && push!(keys, ("NA", missing, last(found["NA"])))
    return keys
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
        haskey(options, :build) && (options[:lookup] = options[:build](options))
        args[:colormap] = RGB.(options[:lookup](collect(range(limits...; length=512))))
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
        sort!(labels; by=l -> ismissing(order[l]) ? (3, 0.0, l) : order[l] isa Number ? (0, Float64(order[l]), l) :
                              order[l] isa CategoricalValue ? (1, Float64(levelcode(order[l])), l) : (2, 0.0, l))
        look = get(guides.options, title, Dict{Symbol,Any}())
        get(look, :reverse, false) && reverse!(labels)
        override = Dict{Symbol,Any}(get(_ggplot_to_makie, k, k) => k in (:shape, :marker) ? to_marker(v) :
                                    k in (:linetype, :linestyle) ? to_linestyle(v) : v
                                    for (k, v) in pairs(get(look, :override_aes, (;))))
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
                merge!(options, override)
                append!(found, vcat(first(es).element(; options...)))
            end
            unique!(e -> (typeof(e), string(e.attributes)), found)
            length(found) == 1 ? only(found) : [found...]
        end
        push!(groups, (title, labels, elements))
    end
    return groups
end

"""
Internal function. The layouts with legends and colorbars, by their place on the page.
"""
function guides_layouts(guides::Guides, position, legend_look=Dict{Symbol,Any}(), bar_look=Dict{Symbol,Any}(), page_look=Dict{Symbol,Any}())
    parts = Dict{Any,Vector{Any}}()
    option(title, k, default) = get(get(guides.options, title, Dict{Symbol,Any}()), k, default)
    order(title) = (n = option(title, :order, 0); n == 0 ? 99 : n)
    is_horizontal(title, place) = Symbol(option(title, :direction, get(page_look, :legend_direction, place in (:top, :bottom) ? :horizontal : :vertical))) == :horizontal
    # inside of the plot, legends do not take up space
    inside(place) = place isa Tuple ? (; halign=place[1], valign=place[2], tellwidth=false, tellheight=false) : (;)
    alignment(place) = place isa Tuple ? Dict{Symbol,Any}() : legend_alignment(get(page_look, Symbol(:legend_justification_, place), nothing), place)
    key_width, key_height = get(page_look, :legend_key, (nothing, nothing))
    add(place, order, size, block) = push!(get!(parts, place, []), (order, size, block))

    groups = sort(legend_groups(guides); by=g -> order(g[1]), alg=Base.Sort.DEFAULT_STABLE)
    own_layout(title) = any(k -> haskey(get(guides.options, title, Dict()), k), (:nrow, :ncol, :direction)) || order(title) != 99
    legends = []
    for (title, labels, elements) in groups
        place = option(title, :position, position)
        place == :none && continue
        same = findfirst(l -> l.place == place && !l.own, legends)
        if own_layout(title) || isnothing(same)
            push!(legends, (; place, own=own_layout(title), order=order(title), groups=[(title, labels, elements)]))
        else
            push!(legends[same].groups, (title, labels, elements))
        end
    end
    for l in legends
        title, n = l.groups[1][1], length(l.groups[1][2])
        horizontal = is_horizontal(title, l.place)
        look = merge(legend_look, alignment(l.place))
        horizontal && (look = merge(Dict(:titleposition => :left), look, Dict(:orientation => :horizontal, :tellheight => true, :tellwidth => !(l.place in (:top, :bottom)))))
        rows, columns = option(title, :nrow, nothing), option(title, :ncol, nothing)
        if horizontal
            isnothing(rows) && !isnothing(columns) && (rows = cld(n, columns))
            isnothing(rows) || (look[:nbanks] = rows)
        else
            isnothing(columns) && !isnothing(rows) && (columns = cld(n, rows))
            isnothing(columns) || (look[:nbanks] = columns)
        end
        add(l.place, l.order, sum(length(g[2]) + 1 for g in l.groups), Makie.SpecApi.Legend(
            [g[3] for g in l.groups], [g[2] for g in l.groups], [g[1] for g in l.groups]; look..., inside(l.place)...))
    end
    for title in sort(collect(keys(guides.colorbars)))
        place = option(title, :position, position)
        place == :none && continue
        look = is_horizontal(title, place) ? (; vertical=false, flipaxis=false, tellwidth=false, width=200) :
               place isa Tuple ? (; height=150) : (;)
        # as in ggplot2, a bar is as long as five keys
        long, thick = is_horizontal(title, place) ? (:width => key_width, :size => key_height) : (:height => key_height, :size => key_width)
        look = merge(bar_look, alignment(place), Dict{Symbol,Any}(pairs(look)))
        isnothing(last(long)) || (look[first(long)] = 5 * last(long))
        isnothing(last(thick)) || (look[first(thick)] = last(thick))
        add(place, order(title), 0, Makie.SpecApi.Colorbar(; guides.colorbars[title]..., label=title, look..., inside(place)...))
    end
    for options in guides.custom
        place = get(options, :position, position)
        place == :none || add(place, get(options, :order, 0) == 0 ? 99 : options[:order], 1, options[:block])
    end

    return Dict{Any,Any}(map(collect(parts)) do (place, found)
        sort!(found; by=first, alg=Base.Sort.DEFAULT_STABLE)
        # long legends leave no room for a colorbar below them
        side_by_side = haskey(page_look, :legend_box) ? Symbol(page_look[:legend_box]) == :horizontal : place in (:top, :bottom) || (length(found) > 1 && sum(p[2] for p in found) > 7)
        gap = get(page_look, side_by_side ? :legend_spacing_x : :legend_spacing_y, nothing)
        gaps = isnothing(gap) || length(found) < 2 ? (;) : (; (side_by_side ? :colgaps : :rowgaps) => fill(Makie.Fixed(gap), length(found) - 1))
        place => Makie.SpecApi.GridLayout([(side_by_side ? (1, i) : (i, 1)) => p[3] for (i, p) in enumerate(found)]; gaps...,
            tellheight=!(place in (:left, :right)), tellwidth=!(place in (:top, :bottom)))
    end)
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
