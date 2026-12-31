function get_options(geom_list)
    options = Dict()
    palette = Dict()
    legend = Dict()
    for geom in geom_list
        merge!(options, geom.axis_options.opt)
        merge!(palette, geom.axis_options.palette)
        merge!(legend, geom.axis_options.legend_options)
    end
    return AxisOptions(options, palette, legend)
end

"""
Internal function. The options of `a` with the ones of `b` added to them.
"""
function merge_options(a::AxisOptions, b::AxisOptions)
    # copies, so that adding to a plot does not change the original
    palette, legend_options, opt, o = copy(a.palette), copy(a.legend_options), a.opt, b.opt
    # these can be set by more than one function
    shared = Dict{Symbol,Any}()
    for k in (:x_include, :y_include, :x_discrete, :y_discrete, :_theme, :_geom_theme)
        haskey(opt, k) && haskey(o, k) || continue
        shared[k] = k in (:x_include, :y_include) ? vcat(opt[k], o[k]) : k == :_theme ? mergewith(merge_element, opt[k], o[k]) : merge(opt[k], o[k])
    end
    merge!(palette, b.palette)
    for (scale, options) in b.legend_options
        # a new scale replaces the old one, but keeps what was set by functions such as labs
        if haskey(legend_options, scale) && !(haskey(options, :build) && haskey(legend_options[scale], :build))
            legend_options[scale] = merge(legend_options[scale], options)
        else
            legend_options[scale] = options
        end
    end
    return AxisOptions(merge(opt, o, shared), palette, legend_options)
end

Base.:+(a::AxisOptions, b::AxisOptions) = merge_options(a, b)

const _components = Union{Geom,Aesthetics,AxisOptions,FacetOptions,Attributes,GGTheme,AbstractDataFrame}

function flatten_components(items, out=Union{_components,Vector{Geom}}[])
    for i in items
        if i isa Union{_components,Vector{Geom}}
            push!(out, i)
        elseif i isa AbstractVector
            flatten_components(i, out)
        elseif !isnothing(i)
            throw(ArgumentError("A $(typeof(i)) can't be added to a plot."))
        end
    end
    return out
end

function Base.:+(x::GGPlot, y::Union{Geom,Vector{Geom},Aesthetics,AxisOptions,FacetOptions,Attributes,GGTheme,AbstractDataFrame,AbstractVector,Nothing}...)::GGPlot

    # a vector adds everything that is in it, and nothing adds nothing
    y = flatten_components(y)
    themes = [as_theme(i) for i in y if i isa Union{Attributes,GGTheme}]
    theme = isempty(themes) ? x.theme : themes[end].base

    # a data frame replaces the default data
    tables = [i for i in y if i isa AbstractDataFrame]
    data = isempty(tables) ? x.data : to_dataframe(tables[end])

    facet = [i for i in y if i isa FacetOptions]
    facet_options = length(facet) == 0 ? x.facet_options :
                    isempty(facet_variables(facet[end])) ? nothing : facet[end]

    options = x.axis_options
    for item in y
        if item isa Union{Attributes,GGTheme}
            # a complete theme replaces everything that was changed before
            kept = filter(p -> !(p.first in (:_theme, :_geom_theme)), options.opt)
            options = AxisOptions(merge(kept, as_theme(item).options.opt), options.palette, options.legend_options)
        elseif item isa Union{Geom,Vector{Geom},AxisOptions}
            options = merge_options(options, item isa Vector{Geom} ? get_options(item) : item isa Geom ? item.axis_options : item)
        end
    end
    opt, palette, legend_options = options.opt, options.palette, options.legend_options

    aes = merge(x.default_aes, [i.named for i in y if i isa Aesthetics]...)

    if !haskey(opt, :xlabel) && haskey(aes, :x)
        opt[:xlabel] = aes_title(aes[:x], :x)
    end
    if !haskey(opt, :ylabel) && haskey(aes, :y)
        opt[:ylabel] = aes_title(aes[:y], :y)
    end

    combined_axis_options = AxisOptions(
        opt,
        palette,
        legend_options
    )

    result = GGPlot(
        vcat(x.geoms, # if there are geoms or lists of geoms, append them to the ggplot's geoms
            [i isa Geom ? [i] : i for i in y if i isa Union{Geom,Vector{Geom}}]...),
        aes,
        data,
        combined_axis_options,
        theme,
        facet_options
    )

    remember_plot(result)
    return result
end

@testitem "layers are drawn in the order they are added" setup=[TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = species, y = body_mass_g)) + geom_violin(draw_quantiles=0.5) + geom_boxplot()
    @test [g.args["geom_name"] for g in p.geoms] == ["geom_violin", "geom_violin_quantiles", "geom_boxplot"]
end

@testitem "components that are in a vector, and constant positions" setup=[TidierPlotsSetup, MapSetup] begin
    base = ggplot(penguins, @aes(species, body_mass_g)) + geom_point()
    p = base + [geom_boxplot(), labs(title="A"), nothing, [coord_flip()]]
    @test length(p.geoms) == 2 && length((base + nothing).geoms) == 1
    @test plot_will_render(p)
    @test_throws ArgumentError base + [1]

    # calculated aesthetics
    counts(p) = sort(TidierPlots.layer_data(p).y)
    expected = sort(combine(groupby(penguins, :species), nrow => :n).n)
    @test counts(ggplot(penguins, @aes(string(species))) + geom_bar()) == expected
    @test counts(ggplot(penguins) + geom_bar(@aes(species))) == expected
    @test sum(counts(ggplot(penguins, @aes(string(species), fill = string(sex))) + geom_bar())) == nrow(penguins)
    @test length(counts(ggplot(penguins, @aes(cut_number(body_mass_g, 4))) + geom_bar())) == 4

    # positions without a name
    spread = DataFrame(t=["a", "b"], m=[1.0, 2], lo=[0.5, 1], hi=[2.0, 3])
    for g in (geom_smooth(@aes(bill_length_mm, bill_depth_mm)), geom_stem(@aes(bill_length_mm, bill_depth_mm)))
        @test plot_will_render(ggplot(penguins) + g)
    end
    for f in (geom_pointrange, geom_crossbar, geom_errorbar)
        @test plot_will_render(ggplot(spread) + f(@aes(t, m, ymin = lo, ymax = hi)))
    end

    # one end of all rectangles
    d = DataFrame(a=[1, 3], b=[2, 4], g=["u", "v"])
    r = drawn(ggplot(d) + geom_rect(@aes(xmin = a, xmax = b, fill = g), ymin=0, ymax=5))
    @test sum(length(l.args[1]) for l in r) >= 2
    @test plot_will_render(ggplot(penguins, @aes(species, body_mass_g)) + geom_text(@aes(label = species), y=3000))

    # groups are numbers
    ridges = drawn(ggplot(penguins, @aes(body_mass_g, fill = species)) +
                   geom_ribbon(@aes(ymin = after_stat(group), ymax = after_stat(group + ndensity)), stat="density"))
    @test length(ridges) >= 3
    @test plot_will_render(ggplot(penguins, @aes(species, body_mass_g)) + geom_boxplot(outlier_shape=nothing))
end

@testitem "stacks with groups, room for categories, and computed ribbons" setup=[TidierPlotsSetup] begin
    df = DataFrame(x=["1", "1", "2", "2"], y=[1, 3, 2, 1], grp=["a", "b", "a", "b"])
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    # Makie stacks the bars of one plot
    @test length(axis(ggplot(df, @aes(x, y, group=grp)) + geom_col(@aes(fill=grp))).plots) == 1

    # the violins are beside the first and last category
    v = DataFrame(x=repeat(["a", "b", "c"], inner=20), y=repeat(1.0:20, 3), g=[fill("2", 20); fill("1", 10); fill("2", 10); fill("1", 20)])
    figure, _ = draw_ggplot(ggplot(v, @aes(x, y, fill=g)) + geom_violin())
    Makie.update_state_before_display!(figure)
    shown = only(a for a in figure.content if a isa Makie.Axis).finallimits[]
    @test minimum(shown)[1] < 1 && maximum(shown)[1] > 3

    # statistics can be used by geoms that rename their aesthetics
    r = layer_data(ggplot(v, @aes(y, color=g, fill=g)) + geom_ribbon(@aes(ymin=after_stat(group), ymax=after_stat(group + ndensity)), stat="density"))
    @test length(unique(r.fill)) == 2
    @test sort(unique(r.lower)) == [1, 2]
    @test maximum(r.upper) ≈ 3

    # names of colors are colors, and not categories
    c = layer_data(ggplot(df, @aes(y, y, color=y)) + geom_point() + scale_custom("color", v -> [i > 1 ? "red" : "blue" for i in v]))
    @test c.color == [RGB(0, 0, 1), RGB(1, 0, 0), RGB(1, 0, 0), RGB(0, 0, 1)]

    # points with an outline
    p = only(axis(ggplot(df, @aes(y, y)) + geom_point(@aes(shape=grp), fill="white", color="red") + guides(shape="none")).plots)
    @test p.kwargs[:strokewidth] == 1

    # a guide beside the plot does not change its height
    figure, _ = draw_ggplot(ggplot(df, @aes(y, y)) + geom_point() + guides(note=guide_custom(Makie.SpecApi.Label(text="Hello"))))
    Makie.update_state_before_display!(figure)
    @test Makie.widths(only(a for a in figure.content if a isa Makie.Axis).scene.viewport[])[2] > 300
end

@testitem "plots of the articles" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots

    # missing values are a group of their own in a stack
    df = DataFrame(group=["1", "1", "2", "2"], outcome=["yes", "no", "yes", missing])
    bars = layer_data(ggplot(df, @aes(x = group, fill = outcome)) + geom_bar())
    @test sort(unique(bars.stack)) == [1, 2, 3]

    # columns of categories on y are horizontal
    n = DataFrame(party=["a", "a", "b"], n=[1, 3, 5], o=["x", "y", "x"])
    @test only(drawn(ggplot(n, @aes(y = party, x = n)) + geom_col())).kwargs[:direction] == :x
    @test sum(layer_data(ggplot(n, @aes(y = party, x = n, fill = o)) + geom_col(position="fill")).x) ≈ 2
    @test only(drawn(ggplot(n, @aes(x = party, y = n)) + geom_col(direction=:x))).kwargs[:direction] == :x

    # reference lines have their own data
    lines = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point() + geom_vline(DataFrame(at=[3000, 4000]), @aes(xintercept = at))
    @test drawn(lines)[2].args[1] == [3000, 4000]

    # constants, in arguments and mappings
    s = drawn(ggplot(DataFrame(y=1:2, lty=["11", "f8"]), @aes(y = y, yend = y)) + geom_segment(@aes(linetype = lty), x=0, xend=5) + scale_linetype_identity())
    @test length(s) == 2 && all(l -> l.args[1] == [0, 5] && l.kwargs[:linestyle] isa Makie.Linestyle, s)
    @test layer_data(ggplot(n, @aes(1, n)) + geom_point()).x == [1, 1, 1]

    # numbers for the sides of text at ticks
    q = find_axis(TidierPlots.as_GridLayout(ggplot(n, @aes(party, n)) + geom_point() + theme(axis_text_x=element_text(angle=90, vjust=0.5, hjust=1))))
    @test q.kwargs[:xticklabelalign] == (:right, :center)
end
