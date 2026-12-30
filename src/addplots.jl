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

function Base.:+(x::GGPlot, y::Union{Geom,Vector{Geom},Aesthetics,AxisOptions,FacetOptions,Attributes}...)::GGPlot

    themes = [i for i in y if i isa Attributes]
    theme = length(themes) == 0 ? x.theme : themes[end]

    facet = [i for i in y if i isa FacetOptions]
    facet_options = length(facet) == 0 ? x.facet_options :
                    isempty(facet_variables(facet[end])) ? nothing : facet[end]

    # copies, so that adding to a plot does not change the original
    opt = copy(x.axis_options.opt)
    palette = copy(x.axis_options.palette)
    legend_options = copy(x.axis_options.legend_options)

    for item in [i for i in y if typeof(i) <:
                 Union{Geom,Vector{Geom},AxisOptions}]

        if item isa Vector{Geom}
            item = get_options(item)
        end

        o = item isa AxisOptions ? item.opt :
            item.axis_options.opt
        p = item isa AxisOptions ? item.palette :
            item.axis_options.palette
        l = item isa AxisOptions ? item.legend_options :
            item.axis_options.legend_options

        # these can be set by more than one function
        shared = Dict{Symbol,Any}(k => k in (:x_include, :y_include) ? vcat(opt[k], o[k]) : merge(opt[k], o[k])
                                  for k in (:x_include, :y_include, :x_discrete, :y_discrete) if haskey(opt, k) && haskey(o, k))
        opt = merge(opt, o, shared)

        for (scale, options) in p
            palette[scale] = options
        end

        for (scale, options) in l
            # a new scale replaces the old one, but keeps what was set by functions such as labs
            if haskey(legend_options, scale) && !(haskey(options, :build) && haskey(legend_options[scale], :build))
                legend_options[scale] = merge(legend_options[scale], options)
            else
                legend_options[scale] = options
            end
        end
    end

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
        x.data, # the default data is passed on to the final ggplot
        combined_axis_options,
        theme,
        facet_options
    )

    return result
end

@testitem "layers are drawn in the order they are added" setup=[TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = species, y = body_mass_g)) + geom_violin(draw_quantiles=0.5) + geom_boxplot()
    @test [g.args["geom_name"] for g in p.geoms] == ["geom_violin", "geom_violin_quantiles", "geom_boxplot"]
end
