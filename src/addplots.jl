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

function Base.:+(x::GGPlot, y::Union{Geom,Vector{Geom},Aesthetics,AxisOptions,FacetOptions,Attributes,GGTheme,AbstractDataFrame}...)::GGPlot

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
