# geoms with points that can have a fill and an outline
const _point_geoms = ("geom_point", "geom_jitter", "geom_quasirandom", "geom_beeswarm")

# geoms that are colored by the number of observations
const _binned_geoms = ("geom_bin_2d", "geom_hex")

# which color scales apply to a column of colors, from weakest to strongest. Geoms that are
# filled use Makie's `color` for `fill` and `strokecolor` for `color`. A color scale also applies
# to `fill` when nothing is mapped to `color`
function color_scale_keys(col::Symbol, raw_aes, special_aes::Dict, geom_name)
    has_color = haskey(raw_aes, :color)
    from_fill = haskey(raw_aes, :fill) && (get(special_aes, :fill, :fill) == col ||
                                           (col == :color && geom_name in _point_geoms))
    from_fill && return has_color ? [:fill] : [:color, :fill]
    has_color && return unique([:color, col])
    geom_name in _binned_geoms && return [:color, :fill]
    return [col]
end

# the options of the scale of an aesthetic that has no scale in the plot
function default_scale(col::Symbol, numeric::Bool, geom_name)
    options = Dict{Symbol,Any}(:values => [], :build => build_lookup)
    col in _color_aes && return merge!(options, Dict(:scale => "color", :type => numeric ? "continuous" : "discrete"))
    col == :marker && return merge!(options, Dict(:scale => "shape", :type => "discrete"))
    col == :linestyle && return merge!(options, Dict(:scale => "linetype", :type => "discrete"))
    col == :markersize && geom_name == "geom_count" &&
        return merge!(options, Dict(:scale => "size", :type => "continuous", :range => (5, 25), :area => true))
    col == :fontsize && return merge!(options, Dict(:scale => "size", :type => numeric ? "continuous" : "discrete", :range => (10, 24)))
    col in (:markersize, :linewidth, :alpha) && return merge!(options, Dict(
        :scale => col == :markersize ? "size" : string(col), :type => numeric ? "continuous" : "discrete"))
    return Dict{Symbol,Any}()
end

# colors, line styles and markers can be given as text
function convert_argument(value, arg, makie_attr, geom_name)
    makie_attr == :linestyle && return to_linestyle(value)
    makie_attr == :marker && return to_marker(value)
    makie_attr == :linecap && return Symbol(value)
    makie_attr == :joinstyle && return get(_joinstyles, string(value)) do
        throw(ArgumentError("linejoin should be \"round\", \"mitre\" or \"bevel\", not \"$value\""))
    end
    if makie_attr in _color_aes || endswith(string(makie_attr), "color")
        return value isa Union{AbstractString,Symbol} ? try_convert(Colors.RGBA, value, arg, geom_name) : value
    end
    expected = get(_makie_expected_type, arg, get(_makie_expected_type, string(makie_attr), Any))
    return try_convert(expected, value, arg, geom_name)
end

# run a statistic separately in every facet, then bring back the columns it did not return,
# such as colors, if they have a single value in the group
function run_post_function(f, aes_dict, args_dict, required_aes, aes_df)
    f === do_nothing && return (aes_dict, args_dict, required_aes, aes_df)
    out = DataFrame[]
    # what has to be the same in every facet: the range of the data, and the levels of text
    aes_df = copy(aes_df)
    ranges, steps = Dict{Symbol,Any}(), Dict{Symbol,Any}()
    for col in intersect([:x, :y], propertynames(aes_df))
        v = aes_df[!, col]
        nonmissingtype(eltype(v)) <: Number && (ranges[col] = extrema(v))
        steps[col] = _is_discrete(v) ? 1.0 : nonmissingtype(eltype(v)) <: Number ? value_spacing(v) : 1.0
    end
    for col in setdiff(propertynames(aes_df), [:group, :facet, :text])
        v = aes_df[!, col]
        nonmissingtype(eltype(v)) <: AbstractString && !(v isa CategoricalArray) && (aes_df[!, col] = CategoricalArray(v))
    end
    args_dict = merge(args_dict, Dict{Symbol,Any}(:data_range => ranges, :data_resolution => steps))
    parts = hasproperty(aes_df, :facet) && !(f isa WholeLayer) ? [DataFrame(g) for g in groupby(aes_df, :facet)] : [aes_df]
    result_aes, result_args, result_required = aes_dict, args_dict, required_aes
    for part in parts
        a, r, req, df = f(copy(aes_dict), copy(args_dict), copy(required_aes), part)
        result_aes, result_args, result_required = a, r, req
        if hasproperty(part, :facet) && !hasproperty(df, :facet)
            df.facet = fill(first(part.facet), nrow(df))
        end
        if hasproperty(df, :group)
            for col in setdiff(propertynames(part), propertynames(df), Symbol.(req), _x_positions, _y_positions, [:weight])
                if nrow(df) == 0
                    df[!, col] = part[1:0, col]
                    continue
                end
                values = Dict{Any,Any}()
                constant = true
                for (g, v) in zip(part.group, part[!, col])
                    isequal(get!(values, g, v), v) || (constant = false; break)
                end
                if constant && all(g -> haskey(values, g), df.group)
                    df[!, col] = [values[g] for g in df.group]
                    if part[!, col] isa CategoricalArray
                        df[!, col] = CategoricalArray(df[!, col]; levels=levels(part[!, col]))
                    end
                end
            end
        end
        push!(out, df)
    end
    return result_aes, result_args, result_required, reduce(vcat, out)
end

# a statistic that works on one group at a time
function by_group(f)
    return function (aes_dict, args_dict, required_aes, plot_data)
        out = DataFrame[]
        a, r, req = aes_dict, args_dict, required_aes
        for g in groupby(plot_data, :group)
            a, r, req, df = f(copy(aes_dict), copy(args_dict), copy(required_aes), DataFrame(g))
            push!(out, df)
        end
        return a, r, req, reduce(vcat, out)
    end
end

# what the axis shows that is calculated by a geom
const _computed_axes = Dict("geom_bar" => "count", "geom_histogram" => "count", "geom_freqpoly" => "count",
    "geom_density" => "density", "stat_ecdf" => "ecdf", "geom_dotplot" => "count")

function computed_titles(geom_name, raw_aes, args)
    stat = string(get(args, "stat", ""))
    geom_name = get(Dict("count" => "geom_bar", "bin" => "geom_bar", "density" => "geom_density", "ecdf" => "stat_ecdf"), stat, geom_name)
    haskey(_computed_axes, geom_name) || return Dict{Symbol,Any}()
    sideways = haskey(raw_aes, :y) && !is_after_stat(raw_aes[:y]) || Symbol(get(args, "direction", :none)) == (geom_name == "geom_density" ? :y : :x)
    axis = sideways ? :x : :y
    haskey(raw_aes, axis) && return Dict{Symbol,Any}(Symbol(axis, "label") => aes_title(raw_aes[axis], axis))
    return Dict{Symbol,Any}(Symbol(axis, "label") => string(get(args, "normalization", _computed_axes[geom_name])))
end

# the links between the axes of layouts. Makie only keeps the ones of the outermost layout, so they
# have to be passed on when layouts are nested
axis_links(layouts) = (;
    xaxislinks=Vector{Makie.BlockSpec}[g for l in layouts for g in l.xaxislinks],
    yaxislinks=Vector{Makie.BlockSpec}[g for l in layouts for g in l.yaxislinks])

# some statistics are calculated before the aesthetics are evaluated, which can use the results
function use_computed!(aes_dict, stat_aes, args_dict)
    for (k, v) in collect(stat_aes)
        issubset(source_columns(v), get(args_dict, "computed", Symbol[])) || continue
        aes_dict[k] = v
        delete!(stat_aes, k)
    end
end

# replace a limit that is `nothing` by the end of the data, if Makie can't do it
function close_limits(limits, data)
    (limits isa Tuple && length(limits) == 2 && !isempty(data)) || return limits
    a, b = limits
    lo, hi = extrema(data)
    pad = 0.05 * (hi - lo)
    isnothing(b) && !isnothing(a) && a >= 10 && hi > a && return (a, hi + pad)
    isnothing(a) && !isnothing(b) && b <= 0 && lo < b && return (lo - pad, b)
    return limits
end

# the part of axis `i` that is visible: the limits, or the data and a margin
function shown_range(data, limits, i)
    lo, hi = isempty(data) ? (0.0, 1.0) : extrema(data)
    lo == hi && ((lo, hi) = (lo - 0.5, hi + 0.5))
    pad = 0.05 * (hi - lo)
    limit = limits isa Tuple && length(limits) == 2 ? limits[i] : nothing
    a, b = limit isa Union{Tuple,AbstractVector} && length(limit) == 2 ? limit : (nothing, nothing)
    lo, hi = something(a, lo - pad), something(b, hi + pad)
    return lo < hi ? (lo, hi) : (hi, lo)
end

# `inspect` is a function that gets the number of each layer, and its data
function as_GridLayout(plot::GGPlot; inspect=nothing)
    plot = prepare_facets(turn_layers(plot))
    layers = Dict{Tuple,Vector{LayerSpec}}()
    axis_options = Dict{Symbol,Any}()
    guides = Guides()
    axis_titles = Dict{Symbol,Any}() # for axes that show something that is calculated

    opt = copy(plot.axis_options.opt)
    coord = pop!(opt, :coord, CoordOptions())
    elements = pop!(opt, :_theme, Dict{Symbol,Any}())
    geom_theme = merge(_geom_theme, pop!(opt, :_geom_theme, Dict{Symbol,Any}()))
    legend_position = legend_place(something(get(elements, :legend_position, nothing), :right))
    legend_position isa Tuple && !isnothing(get(elements, :legend_position_inside, nothing)) && (legend_position = Tuple(elements[:legend_position_inside]))
    caption = pop!(opt, :caption, "")
    tag = pop!(opt, :tag, "")
    dictionary = pop!(opt, :dictionary, nothing)
    delete!(delete!(opt, :alt), :alt_insight) # only for get_alt_text
    for k in (:xlabel, :ylabel)
        haskey(opt, k) && (opt[k] = translate_title(dictionary, opt[k]))
    end
    limits = Any[pop!(opt, :x_limits, nothing), pop!(opt, :y_limits, nothing)]
    plot = evaluate_functions(plot, limits[1], opt)
    ranges = Any[Float64[], Float64[]]
    position_opt = Dict{Symbol,Any}(k => pop!(opt, k) for k in (:x_oob, :y_oob, :x_binned, :y_binned) if haskey(opt, k))
    position_opt[:x_limits], position_opt[:y_limits] = limits
    discrete_opt = Dict{Symbol,Dict{Symbol,Any}}(axis => pop!(opt, Symbol(axis, :_discrete), Dict{Symbol,Any}()) for axis in (:x, :y))
    included = Dict{Symbol,Vector{Any}}(axis => pop!(opt, Symbol(axis, :_include), Any[]) for axis in (:x, :y))
    expansions = Any[pop!(opt, :x_expand, nothing), pop!(opt, :y_expand, nothing)]
    categories = Dict{Symbol,Vector{String}}()
    for axis in (:x, :y)
        texts = filter(_is_category, included[axis])
        filter!(!_is_category, included[axis])
        domain = axis_categories(plot, axis, isempty(texts) ? discrete_opt[axis] : merge(discrete_opt[axis], Dict(:include => texts)))
        isnothing(domain) || (categories[axis] = domain)
    end
    edges = Dict{Symbol,Vector{Float64}}()
    for axis in (:x, :y)
        bins = binned_edges(plot, position_opt, axis)
        isnothing(bins) && continue
        edges[axis] = bins
        get!(opt, Symbol(axis, :ticks), bins[2:end-1])
    end
    geographic = nothing # whether maps are in longitude and latitude, if there are any
    date_axes = Dict{Symbol,Bool}() # axes that show dates, and whether these are all whole days

    facets = plot.facet_options
    facet_positions, facet_strips = Dict{Any,Tuple}(), Dict()
    if !isnothing(facets)
        names_in_order = facet_names(plot)
        facet_positions, facet_strips = position_facets(names_in_order, facets)
        for name in names_in_order
            layers[facet_positions[name]] = LayerSpec[]
        end
    end

    # for coord_sf: the reference system of the map, and the layers that are in it already
    map_crs, placed = Ref{Any}(coord.crs), IdDict{LayerSpec,Bool}()

    domains = shared_domains(plot)

    for (layer, geom) in enumerate(plot.geoms)
        if haskey(geom.args, "annotation")
            # it is drawn when the size of the panels is known
            for p in (isnothing(facets) ? [(1, 1)] : collect(keys(layers)))
                push!(get!(layers, p, LayerSpec[]), LayerSpec(:Annotation, Any[geom.args["annotation"]], Dict{Symbol,Any}()))
            end
            continue
        end
        geom = with_stat(geom)
        geom_name = geom.args["geom_name"]
        verbose[] && println("Preparing geom: $geom_name.")

        # use the dataframe from the geom if present, else ggplot one
        plot_data = isnothing(geom.data) ? plot.data : geom.data

        # inherit any aes specified in ggplot, unless inherit_aes is false
        aes_dict = get(geom.args, "inherit_aes", true) ?
                   merge(plot.default_aes, geom.aes) : copy(geom.aes)
        # reference lines do not depend on the variables on the axes
        inherited(k) = k in (:x, :y) && geom_name in ("geom_hline", "geom_vline", "geom_abline", "geom_hspan", "geom_vspan") && !haskey(geom.aes, k)
        aes_dict = Dict{Symbol,Pair}(k => v for (k, v) in aes_dict if !inherited(k))

        raw_aes = Dict{Symbol,Pair}((k == :colour ? :color : k) => v for (k, v) in aes_dict)

        # values of the theme are the same as arguments
        layer_args = copy(geom.args)
        for (k, mapping) in collect(aes_dict)
            last(mapping) isa FromTheme || continue
            layer_args[string(k)] = geom_theme[last(mapping).name]
            delete!(aes_dict, k)
            delete!(raw_aes, k)
        end

        # these are added when the statistic of the geom has been calculated, or when scales have been applied
        stat_aes = Dict{Symbol,Pair}(k => stat_stage(v) for (k, v) in aes_dict if !isnothing(stat_stage(v)))
        scale_aes = Dict{Symbol,Pair}(k => scale_stage(v) for (k, v) in aes_dict if !isnothing(scale_stage(v)))
        filter!(p -> !(last(p.second) isa Union{AfterStat,AfterScale}), aes_dict)
        filter!(p -> !(last(p.second) isa AfterScale), raw_aes)

        # a position can be the same for all rows
        for k in Symbol.(geom.required_aes)
            constant = get(layer_args, string(k), nothing)
            constant isa Union{Number,AbstractString,TimeType} && !isnothing(plot_data) && !haskey(geom.aes, k) || continue
            k in _x_positions || k in _y_positions || k in (:xend, :yend) || continue
            plot_data = copy(plot_data; copycols=false)
            plot_data[!, Symbol("__constant_", k)] .= constant
            aes_dict[k] = Symbol("__constant_", k) => identity
            delete!(layer_args, string(k))
        end

        # drawing never changes the geom, so that a plot can be drawn more than once
        args_dict = resolve_position!(layer_args)
        sideways = !isnothing(plot_data) && is_sideways(geom_name, aes_dict, args_dict, plot_data)
        layer_axes = Dict{Symbol,Any}() # options for the axes that this layer adds

        isnothing(plot_data) || (plot_data = discrete_positions!(aes_dict, scale_positions!(aes_dict, plot_data, position_opt, edges), categories))

        isnothing(plot_data) || (plot_data = remove_missing(aes_dict, plot_data, geom_name, get(geom.args, "na_rm", false)))

        # until the layer is drawn, its x and y have changed places
        if sideways
            aes_dict, stat_aes = swap_aes(aes_dict), swap_aes(stat_aes)
            swap_arguments!(args_dict)
        end
        facet_cols = isnothing(facets) ? Symbol[] : facet_columns(facets)
        in_data = [c for c in facet_cols if hasproperty(plot_data, c)]
        args_dict["facet_cols"] = in_data

        args_dict["scales"] = Dict(axis => get(opt, Symbol(sideways ? _swapped_aes[axis] : axis, :scale), identity) for axis in (:x, :y))
        aes_dict, args_dict, plot_data = calculate_stat(geom, aes_dict, raw_aes, args_dict, plot_data)
        use_computed!(aes_dict, stat_aes, args_dict)

        coord.kind == :sf && (args_dict["sf_crs"] = map_crs)

        # apply function if required to edit the aes/args/data
        aes_dict, args_dict, required_aes, plot_data =
            geom.pre_function(aes_dict, args_dict, copy(geom.required_aes), plot_data)

        haskey(args_dict, "geographic") && (geographic = something(geographic, false) || args_dict["geographic"])
        guide_geom = get(args_dict, "legend_geom", geom_name)

        use_computed!(aes_dict, stat_aes, args_dict)
        computed = pop!(args_dict, "computed", Symbol[])

        # some geoms can be drawn in more than one way
        visual = get(args_dict, "visual", geom.visual)

        # makie does not show strokes by default
        ggplot_to_makie_geom = merge(_ggplot_to_makie, geom.special_aes)
        warn_unused_aes(geom, geom_name, ggplot_to_makie_geom, visual, required_aes, args_dict)
        aes_dict_makie = Dict{Symbol,Union{Symbol,Pair}}()
        for (aes_symbol, column_name) in aes_dict
            gg_aes = Symbol(aes_symbol)
            aes_dict_makie[get(ggplot_to_makie_geom, gg_aes, gg_aes)] = column_name
        end
        if haskey(aes_dict_makie, :strokecolor) && !haskey(args_dict, "strokewidth") &&
           !haskey(args_dict, "stroke")
            args_dict["strokewidth"] = 1
        end

        # an outline that is given as a constant is visible, too
        if any(haskey(args_dict, string(k)) && get(ggplot_to_makie_geom, k, k) == :strokecolor
               for k in (:color, :colour)) && !haskey(args_dict, "strokewidth") && !haskey(args_dict, "stroke")
            args_dict["strokewidth"] = 1
        end

        verbose[] && println("Translated aes dict:")
        verbose[] && println(aes_dict_makie)

        # build a new dataframe with column names equal to the required aesthetics
        # aes is a symbol, the target column name
        # rule is a pair, the source columns and function to apply
        aes_df_list = DataFrame[select(plot_data, rule[1] => rule[2] => aes) for (aes, rule) in aes_dict_makie]
        isempty(aes_df_list) && continue
        aes_df = hcat(aes_df_list...)

        if !isnothing(inspect)
            for c in setdiff(intersect(computed, propertynames(plot_data)), keys(raw_aes), [:colour])
                hasproperty(aes_df, c) || (aes_df[!, c] = plot_data[!, c])
            end
        end
        if !isnothing(facets)
            panel, rows = facet_rows(plot_data, facets, names_in_order)
            aes_df = aes_df[rows, :]
            aes_df.facet = panel
        end

        for col in intersect([:x, :y], propertynames(aes_df))
            geom_name in _gap_geoms && eltype(aes_df[!, col]) <: Union{Missing,Real} && any(ismissing, aes_df[!, col]) &&
                (aes_df[!, col] = coalesce.(Float64.(coalesce.(aes_df[!, col], NaN)), NaN))
        end

        # dates are numbers from here on, and the axis turns them back into dates
        for found in (dates_to_numbers!(aes_df), pop!(args_dict, "date_axes", Dict{Symbol,Bool}())), (axis, whole) in found
            sideways && (axis = _swapped_aes[axis])
            date_axes[axis] = get(date_axes, axis, true) & whole
        end

        # if there are no grouping aesthetics and no manually specified group, everything is part of the same group.
        # Otherwise, make a grouping column out of the grouping aesthetics if one doesn't already exist
        if !("group" in names(aes_df))
            grouping_aes = [a for a in intersect(vcat(geom.grouping_aes, isempty(geom.grouping_aes) ? [] : [:linestyle]),
                                propertynames(aes_df)) if _is_discrete(aes_df[!, a])]
            aes_df.group = isempty(grouping_aes) ? fill(1, nrow(aes_df)) :
                           [join(string.(Tuple(row)), "\x1f") for row in eachrow(aes_df[!, grouping_aes])]
        end

        args_dict_makie = Dict{Symbol,Any}()
        supported_kwargs = accepted_options_by_type(visual)

        # nothing to draw
        nrow(aes_df) == 0 && continue

        # after all edits have been made, apply the post_function. It can use options that
        # are not passed to Makie
        stat_args = Dict{Symbol,Any}(Symbol(k) => v for (k, v) in args_dict)
        aes_dict, stat_args, required_aes, aes_df =
            run_post_function(geom.post_function, aes_dict, stat_args, required_aes, aes_df)
        apply_after_stat!(aes_df, stat_aes, ggplot_to_makie_geom, geom_name)
        mergewith!((given, _) -> given, raw_aes, get(stat_args, :calculated_aes, Dict{Symbol,Pair}()))
        merge!(layer_axes, get(stat_args, :axis_options, Dict{Symbol,Any}()))
        merge!(axis_titles, computed_titles(geom_name, raw_aes, geom.args), axis_titles)
        visual = get(stat_args, :visual, visual)
        supported_kwargs = accepted_options_by_type(visual)
        # bars of different groups are stacked, so they have to be in the same plot
        get(stat_args, :merge_groups, false) && (aes_df.group = fill(1, nrow(aes_df)))
        nrow(aes_df) == 0 && continue
        for (arg, value) in stat_args
            arg in _internal_geom_options && continue
            arg in get(stat_args, :stat_options, Symbol[]) && continue
            makie_attr = get(ggplot_to_makie_geom, arg, arg)
            makie_attr in supported_kwargs || throw(ArgumentError("Unsupported argument: $makie_attr"))
            args_dict_makie[makie_attr] = convert_argument(value, string(arg), makie_attr, geom_name)
        end

        merge!(args_dict_makie, get(stat_args, :makie_options, Dict{Symbol,Any}()))

        aes_df = apply_position!(aes_df, Dict{Any,Any}(string(k) => v for (k, v) in stat_args), visual, layer_axes)
        if hasproperty(aes_df, :__width)
            aes_df.width = aes_df.__width
            args_dict_makie[:gap] = 0
        end

        verbose[] && println("Built aes df:")
        verbose[] && @glimpse(aes_df)

        # scales: the ones that were added to the plot, or defaults based on the type of data
        palette = copy(plot.axis_options.palette)
        guide_options = Dict{Symbol,Any}()
        titles = Dict(get(ggplot_to_makie_geom, k, k) => translate_title(dictionary, aes_title(v, k)) for (k, v) in raw_aes)
        if haskey(raw_aes, :fill) && geom_name in _point_geoms
            haskey(raw_aes, :color) && (titles[:strokecolor] = titles[:color])
            titles[:color] = translate_title(dictionary, aes_title(raw_aes[:fill], :fill))
        end
        geom_name in _binned_geoms && !haskey(raw_aes, :fill) && (titles[:color] = "count")
        for col in intersect(vcat(_color_aes, [:marker, :linestyle, :markersize, :fontsize, :linewidth, :alpha]), propertynames(aes_df))
            keys = col in _color_aes ? color_scale_keys(col, raw_aes, geom.special_aes, geom_name) :
                   col == :marker ? [:shape, col] : col == :linestyle ? [:linetype, col] :
                   col in (:markersize, :fontsize) ? [:size, :markersize, col] : [col]
            dates = _is_date(aes_df[!, col])
            numeric = dates || nonmissingtype(eltype(aes_df[!, col])) <: Number
            options = Dict{Symbol,Any}(:name => get(titles, col, string(col)))
            merge!(options, default_scale(col, numeric, geom_name))
            geom_name == "geom_count" && col == :markersize && (options[:name] = "n")
            found = [k for k in keys if haskey(plot.axis_options.palette, k)]
            for k in keys
                merge!(options, get(plot.axis_options.legend_options, k, Dict{Symbol,Any}()))
            end
            shared = get(domains, col in _color_aes ? (:fill in keys && haskey(raw_aes, :fill) ? :fill : :color) : col == :fontsize ? :markersize : col, nothing)
            if !isnothing(shared) && numeric != (eltype(narrow(shared)) <: AbstractString)
                numeric ? (options[:include] = vcat(get(options, :include, []), shared)) : (options[:domain] = String.(shared))
            end
            # the colormap of a layer is used if the plot has no scale
            if col == :color && haskey(stat_args, :colormap) && isempty(found)
                haskey(options, :palette) || merge!(options, Dict(:palette => stat_args[:colormap], :spread => true))
            end
            # legends of points with a fill and an outline can also be set by their names in Makie
            if keys == [:fill] && haskey(plot.axis_options.legend_options, :strokecolor)
                merge!(options, get(plot.axis_options.legend_options, col, Dict{Symbol,Any}()))
            end
            if dates && get(options, :type, "") in ("continuous", "binned")
                whole = all(x -> x isa Date, skipmissing(aes_df[!, col]))
                aes_df[!, col] = date_number.(aes_df[!, col])
                date_options!(options, whole)
            end
            custom = !isempty(found) && !haskey(get(plot.axis_options.legend_options, last(found), Dict()), :build)
            if custom
                palette[col] = col in _color_aes ? named_colors(plot.axis_options.palette[last(found)]) : plot.axis_options.palette[last(found)]
            elseif haskey(options, :build)
                palette[col] = options[:build](options)
            else
                continue
            end
            options[:lookup] = palette[col]
            guide_options[col] = options
        end
        if visual == :Heatmap && get(stat_args, :show_legend, true) && hasproperty(aes_df, :z) && nonmissingtype(eltype(aes_df.z)) <: Number
            add_heatmap_guide!(guides, args_dict_makie, plot.axis_options.legend_options,
                haskey(raw_aes, :z) ? aes_title(raw_aes[:z], :z) : "z", geom_name, layer, aes_df.z)
        end
        delete!(palette, :fill)

        # handle axis ticks when the input variable is a string
        for a in required_aes
            values = aes_df[!, Symbol(a)]
            if nonmissingtype(eltype(values)) <: Union{AbstractString,CategoricalValue}
                cats = values isa CategoricalArray ? values : CategoricalArray(values)
                values isa CategoricalArray || (palette[Symbol(a)] = CategoricalArray)
                layer_axes[Symbol(string(first(string(a))) * "ticks")] = (collect(1:length(levels(cats))), string.(levels(cats)))
            end
        end

        # missing values are the last group
        for col in intersect((:stack, :dodge), propertynames(aes_df))
            any(ismissing, aes_df[!, col]) || continue
            codes = levelcode.(CategoricalArray(aes_df[!, col]))
            aes_df[!, col] = coalesce.(codes, maximum(skipmissing(codes); init=0) + 1)
        end

        # convert all aes columns to the format expected by makie
        drawn = convert_aes_df_types(aes_df, palette)

        # values that a scale has nothing for are not drawn
        visible = trues(nrow(drawn))
        for col in keys(guide_options)
            visible .&= .!ismissing.(drawn[!, col])
        end
        if !all(visible)
            aes_df, drawn = aes_df[visible, :], disallowmissing(drawn[visible, :], collect(keys(guide_options)))
            nrow(drawn) == 0 && continue
        end

        for (col, options) in guide_options
            get(stat_args, :show_legend, true) || continue
            add_guide!(guides, options, guide_geom, layer, col, aes_df[!, col], drawn[!, col], args_dict_makie;
                glyph=get(stat_args, :key_glyph, nothing))
        end

        if !isempty(scale_aes)
            apply_after_scale!(drawn, scale_aes, ggplot_to_makie_geom, args_dict_makie, geom_name)
            hasproperty(drawn, :strokecolor) && !hasproperty(drawn, :strokewidth) && get!(args_dict_makie, :strokewidth, 1)
        end

        isnothing(inspect) || inspect(layer, inspected_data(drawn, raw_aes, ggplot_to_makie_geom, isnothing(facets) ? [] : names_in_order, sideways))

        has_fill = hasproperty(drawn, :color) || haskey(args_dict_makie, :color)
        # colors that are not mapped are black, unless they are given as an argument
        if :color in supported_kwargs
            hasproperty(drawn, :color) ||
                (drawn.color = fill(get(args_dict_makie, :color, get(stat_args, :default_fill, RGB(0, 0, 0))), nrow(drawn)))
            alpha = hasproperty(drawn, :alpha) ? drawn.alpha : fill(1.0, nrow(drawn))
            # alpha values need to be tupled with color
            drawn.color = Any[c isa Tuple ? c : (c, a) for (c, a) in zip(drawn.color, alpha)]
            hasproperty(drawn, :alpha) && select!(drawn, Not(:alpha))
        end

        # the number of groups is the same in every facet, even if some are missing
        for (a, n) in ((:dodge, :n_dodge),)
            hasproperty(drawn, a) && n in supported_kwargs && get!(args_dict_makie, n, maximum(drawn[!, a]))
        end
        # Makie only stacks the bars of one plot
        visual == :BarPlot && hasproperty(drawn, :stack) && (drawn.group = ones(Int, nrow(drawn)))
        # the first group is at the top of a stack
        visual == :BarPlot && hasproperty(drawn, :stack) && !get(stat_args, :position_reverse, false) && (drawn.stack = maximum(drawn.stack) + 1 .- drawn.stack)

        hasproperty(drawn, :facet) && (drawn.facet = Any[facet_positions[k] for k in drawn.facet])
        hasproperty(drawn, :facet) || (drawn.facet = Any[(1, 1) for _ in 1:nrow(drawn)])

        for (key, group_df) in pairs(groupby(drawn, [:group, :facet]))
            required_aes_data = Any[]
            for a in required_aes
                data = group_df[!, Symbol(a)]
                if !(Symbol(a) in _verbatim_aes) && eltype(data) <: CategoricalValue
                    data = levelcode.(data)
                end
                push!(required_aes_data, collect(data))
            end

            optional_aes_data = Dict{Symbol,Any}()
            for a in propertynames(group_df)
                (string(a) in required_aes || a in _internal_geom_options) && continue
                a in supported_kwargs || continue
                data = group_df[!, a]
                # for text and labels - strings for these are not categories
                a in _verbatim_aes && (data = verbatim.(data))
                # for geom_density and geom_line
                if !(a in (:dodge, :stack) || a in _verbatim_aes) && length(unique(v -> v isa Makie.Linestyle ? v.value : v, data)) == 1
                    data = first(data)
                else
                    data = collect(data)
                end
                optional_aes_data[a] = data
            end

            options = merge(args_dict_makie, optional_aes_data)
            if visual == :BoxPlot
                haskey(stat_args, :outlier_alpha) && (options[:outlier_alpha] = stat_args[:outlier_alpha])
                complete_boxplot!(options)
            end
            visual == :Raster && coord.kind == :polar &&
                throw(ArgumentError("$geom_name only works with straight axes. Use geom_tile with coord_polar."))
            specs = visual == :Raster ? raster_layers(required_aes_data, options) :
                    visual == :Geometry ? geometry_layers(only(required_aes_data), options, has_fill) :
                    visual == :Ribbon ? ribbon_layers(required_aes_data, options) :
                    [LayerSpec(visual, required_aes_data, options)]
            if haskey(stat_args, :arrow) || haskey(stat_args, :curve)
                specs = [add_arrows(l, get(stat_args, :arrow, nothing), get(stat_args, :curve, nothing)) for l in specs]
            end
            if visual == :BoxPlot
                f, inverse = scale_functions(stat_args, :y)
                f === identity || (specs = box_shapes(only(specs), f, inverse))
            end
            specs = split_widths.(specs)
            if haskey(stat_args, :outside)
                specs = [LayerSpec(:OutsideRug, l.args, merge(l.kwargs, Dict{Symbol,Any}(:side => stat_args[:outside]))) for l in specs]
            end
            sideways && (specs = flip_layer.(specs))
            coord.kind == :sf && haskey(stat_args, :geographic) && foreach(l -> placed[l] = true, specs)
            append!(get!(layers, key.facet, LayerSpec[]), specs)

            if visual == :Geometry
                for parts in only(required_aes_data), p in corners(parts), i in 1:2
                    push!(ranges[sideways ? 3 - i : i], p[i])
                end
            end

            if required_aes == ["points"]
                for i in 1:2, r in required_aes_data[1]
                    covered = r isa Rect2 ? (minimum(r)[i], maximum(r)[i]) : r isa Makie.Polygon ? extrema(p -> p[i], r.exterior) : (r[i],)
                    append!(ranges[sideways ? 3 - i : i], filter(isfinite, covered))
                end
            end
            for (i, prefix) in enumerate("xy"), a in required_aes
                startswith(a, prefix) && a != "z" || continue
                v = required_aes_data[findfirst(==(a), required_aes)]
                eltype(v) <: Number || continue
                append!(ranges[sideways ? 3 - i : i], filter(isfinite, v))
                # stacked bars are as high as their sum
                visual == :BarPlot && i == 2 && append!(ranges[sideways ? 1 : 2],
                    vcat(0, [sum(v[required_aes_data[1] .== x]) for x in unique(required_aes_data[1])]))
            end
        end
        merge!(axis_options, sideways ? flip_options!(layer_axes) : layer_axes)
    end

    # there is room for every category, even if what is drawn for it is beside its place
    for (i, axis) in enumerate((:x, :y))
        (coord.kind == :cartesian && haskey(categories, axis) && !isempty(ranges[i])) || continue
        isnothing(facets) || !(i == 1 ? facets.free_x : facets.free_y) || continue
        ends, (lo, hi) = (1, length(categories[axis])), extrema(ranges[i])
        lo <= ends[1] && ends[2] <= hi || append!(included[axis], ends)
    end

    # invisible lines make room for the values of expand_limits
    for (i, (axis, visual)) in enumerate((:x => :VLines, :y => :HLines))
        isempty(included[axis]) && continue
        at = Float64.(date_number.(included[axis]))
        append!(ranges[i], at)
        foreach(l -> push!(l, LayerSpec(visual, Any[at], Dict{Symbol,Any}(:color => RGBA(0, 0, 0, 0)))), values(layers))
    end
    for i in 1:2
        isnothing(expansions[i]) || (limits[i] = expanded_limits(expansions[i], limits[i], ranges[i]))
    end

    # rename and correct types on all axis options
    for (arg, value) in opt
        if !(Symbol(arg) in _internal_geom_options)
            ex_type = get(_makie_expected_type, arg, Any)
            converted_value = try_convert(ex_type, value, arg, "ggplot")
            makie_attr = get(_ggplot_to_makie, arg, arg)
            axis_options[Symbol(makie_attr)] = converted_value
        end
    end

    for (axis, domain) in categories
        discrete_ticks!(axis_options, axis, domain, discrete_opt[axis])
    end

    for (k, title) in axis_titles
        get!(axis_options, k, title)
    end

    if coord.kind == :sf
        coord, ranges, geographic = prepare_sf!(layers, placed, coord, map_crs[])
        if geographic
            get!(axis_options, :xtickformat, degree_labels(:x))
            get!(axis_options, :ytickformat, degree_labels(:y))
        end
    end

    for (i, zoom) in enumerate((coord.xlim, coord.ylim))
        isnothing(zoom) || (limits[i] = zoom)
    end
    if any(!isnothing, limits)
        old = get(axis_options, :limits, (nothing, nothing))
        axis_options[:limits] = Tuple(isnothing(l) ? old[i] : l for (i, l) in enumerate(limits))
    end

    for (axis, whole_days) in date_axes
        ticks = Symbol(axis, "ticks")
        axis_options[ticks] = to_date_ticks(get(axis_options, ticks, nothing), whole_days)
        minor = get(axis_options, Symbol(axis, "minorticks"), nothing)
        if minor isa Period
            axis_options[Symbol(axis, "minorticks")] = BreaksFunction(l -> date_number.(
                date_breaks(DateTicks(nothing, 5, whole_days, minor), number_date.(l)...)))
        elseif minor isa AbstractVector
            axis_options[Symbol(axis, "minorticks")] = Float64.(date_number.(minor))
        end
    end
    haskey(axis_options, :limits) && (axis_options[:limits] = date_limits(axis_options[:limits]))

    # Makie uses 0 and 10 until it has seen the data, which can be on the wrong side of a limit
    if haskey(axis_options, :limits)
        axis_options[:limits] = Tuple(close_limits(l, r) for (l, r) in zip(axis_options[:limits], ranges))
    end

    apply_coord!(axis_options, coord)
    polar_guides!(axis_options, coord)
    if any(f -> f isa Function && f !== identity, coord.transform)
        shown = Tuple(shown_range(r, nothing, i) for (i, r) in enumerate(ranges))
        for (p, panel) in layers
            layers[p] = reduce(vcat, [curve_layer(l, map(f -> f isa Function ? f : identity, coord.transform), Tuple(isempty(r) ? s : extrema(r) for (r, s) in zip(ranges, shown))) for l in panel]; init=LayerSpec[])
        end
    end

    panel_limits, insets = finish_panels!(layers, ranges, axis_options, facets, coord)

    # maps have a fixed ratio, unless another one is chosen
    is_map = !isnothing(geographic) && !haskey(axis_options, :aspect)
    aspect = nothing
    if is_map || !isnothing(coord.ratio)
        (x0, x1), (y0, y1) = (shown_range(r, get(axis_options, :limits, nothing), i) for (i, r) in enumerate(ranges))
        middle = (y0 + y1) / 2
        ratio = coord.ratio isa Real ? coord.ratio : (geographic === true || coord.ratio == :map) && abs(middle) < 89 ? 1 / cosd(middle) : 1
        aspect = ratio == 1 ? DataAspect() :
                 AxisAspect(((x1 - x0) / ((y1 - y0) * ratio))^(coord.flip ? -1 : 1))
    end

    if coord.flip
        for v in values(layers)
            v .= flip_layer.(v)
        end
        flip_options!(axis_options)
        panel_limits = Dict{Any,Any}(k => reverse(v) for (k, v) in panel_limits)
    end
    isnothing(aspect) || (axis_options[:aspect] = aspect)

    for axis in (:x, :y)
        arrange = pop!(axis_options, Symbol(axis, :_labels), nothing)
        isnothing(arrange) && continue
        ticks = Symbol(axis, :ticks)
        axis_options[ticks] = ArrangedTicks(get(axis_options, ticks, Makie.automatic), axis == :y, arrange...)
    end

    theme_axis_options, legend_look, bar_look, page_look = theme_options(elements, plot.theme, axis_options, coord)
    # options of the axis itself, and of guides, have priority
    axis_options = merge(theme_axis_options, axis_options)
    haskey(page_look, :aspect_ratio) && isnothing(aspect) && (axis_options[:aspect] = AxisAspect(1 / page_look[:aspect_ratio]))

    isempty(layers) && (layers[(1, 1)] = LayerSpec[])
    for options in values(plot.axis_options.legend_options)
        get(options, :guide, :auto) == :custom && push!(guides.custom, options[:guide_options])
    end
    legends = legend_position == :none ? Dict{Any,Any}() : guides_layouts(guides, legend_position, legend_look, bar_look, page_look)

    # titles are written once, above the facets or a legend at the top
    title_text = [(k, pop!(axis_options, k)) for k in (:title, :subtitle)
                  if haskey(axis_options, k) && (!isnothing(facets) || haskey(legends, :top) || coord.kind == :polar)]
    theme_axis = haskey(plot.theme, :Axis) ? plot.theme.Axis : Makie.Attributes()
    look(k, default) = haskey(axis_options, k) ? axis_options[k] :
                       haskey(theme_axis, k) ? Makie.to_value(theme_axis[k]) : default

    positions = sort(collect(keys(layers)))
    axis_titles = Dict{Symbol,Any}()
    panel_options, axis_lengths = Dict(p => haskey(panel_limits, p) ? Dict{Symbol,Any}(:limits => panel_limits[p]) : Dict{Symbol,Any}() for p in positions), Dict()
    if !isnothing(facets)
        for k in (:xlabel, :ylabel)
            axis_titles[k] = pop!(axis_options, k, "")
        end
        coord.kind == :polar && coord.theta == :y && ((axis_titles[:xlabel], axis_titles[:ylabel]) = (axis_titles[:ylabel], axis_titles[:xlabel]))
        # the axes that are free are the ones that are drawn
        coord.flip && (facets = FacetOptions(; (n => getfield(facets, n) for n in fieldnames(FacetOptions))..., free_x=facets.free_y, free_y=facets.free_x,
            space_x=facets.space_y, space_y=facets.space_x))
        coord.kind in (:polar, :map, :sf) || ((panel_options, axis_lengths) = panel_axes!(layers, positions, facets, axis_options, panel_limits))
    end
    if coord.kind == :map
        data = [spec_ranges(l) for p in positions for l in layers[p]]
        shown = Tuple(shown_range(Float64[x for r in data for x in r[i]], get(axis_options, :limits, nothing), i) for i in 1:2)
        # there is nothing beyond the poles
        shown = (shown[1], (max(shown[2][1], -90.0), min(shown[2][2], 90.0)))
        place, breaks = place_functions(coord.projection, sum(shown[1]) / 2)
        axes = [map_axis(layers[p], place, breaks, shown, axis_options, look; format=plain_degrees) for p in positions]
    elseif coord.kind == :sf
        axes = [sf_axis(layers[p], coord, ranges, axis_options, look) for p in positions]
    elseif coord.kind == :polar
        all_layers = reduce(vcat, (layers[p] for p in positions))
        span = drawn_ranges(all_layers, axis_options)
        pixels = 150 / ceil(sqrt(length(positions)))
        axes = [polar_axis(layers[p], coord, axis_options, span, look; pixels) for p in positions]
    else
        axes = [Makie.SpecApi.Axis(plots=Makie.PlotSpec[_makie(l) for l in layers[p]];
            merge(axis_options, panel_options[p])...) for p in positions]
    end

    links = (;)
    if !isnothing(facets) && !(coord.kind in (:polar, :map, :sf))
        links = axis_links(axes, positions, facets)
    end
    if isnothing(facets)
        panels = Makie.SpecApi.GridLayout([(p => axis for (p, axis) in zip(positions, axes))..., insets...]; links...)
    else
        panels = facet_grid_layout(Dict(zip(positions, axes)), facet_strips, insets, facets, axis_options, axis_lengths, look, links, page_look)
        panels = with_axis_titles(panels, axis_titles, axis_options, look, links)
    end

    isempty(legends) && isempty(title_text) && caption == "" && tag == "" && return panels

    # rows of the page: titles, top legend, panels, bottom legend, caption
    row, column = 1, haskey(legends, :left) ? 2 : 1
    page = Any[]
    function text_look(name; kwargs...)
        options = merge(Dict{Symbol,Any}(kwargs), get(page_look, name, Dict{Symbol,Any}()))
        return pop!(options, :visible, true) ? options : nothing
    end
    look(:titlevisible, true) || filter!(t -> t[1] != :title, title_text)
    look(:subtitlevisible, true) || filter!(t -> t[1] != :subtitle, title_text)
    tag_look = text_look(:plot_tag; halign=:left, font=:bold, fontsize=1.2 * look(:titlesize, 16), color=look(:titlecolor, :black))
    caption_look = text_look(:plot_caption; halign=:right, justification=:right, fontsize=0.8 * look(:xlabelsize, 14), color=look(:subtitlecolor, :black))
    if tag != "" && !isnothing(tag_look)
        push!(page, (row, 1) => Makie.SpecApi.Label(; text=tag, tellwidth=false, tag_look...))
        row += 1
    end
    for (k, text) in title_text
        align = look(:titlealign, :center)
        push!(page, (row, column) => Makie.SpecApi.Label(; text=text, tellwidth=false, halign=align, justification=align,
            fontsize=look(k == :title ? :titlesize : :subtitlesize, 16), color=look(k == :title ? :titlecolor : :subtitlecolor, :black),
            font=look(k == :title ? :titlefont : :subtitlefont, k == :title ? :bold : :regular)))
        row += 1
    end
    if haskey(legends, :top)
        push!(page, (row, column) => legends[:top])
        row += 1
    end
    main = row
    push!(page, (row, column) => panels)
    if haskey(legends, :bottom)
        row += 1
        push!(page, (row, column) => legends[:bottom])
    end
    if caption != "" && !isnothing(caption_look)
        row += 1
        push!(page, (row, column) => Makie.SpecApi.Label(; text=caption, tellwidth=false, caption_look...))
    end
    haskey(legends, :left) && push!(page, (main, 1) => legends[:left])
    haskey(legends, :right) && push!(page, (main, column + 1) => legends[:right])
    for (place, layout) in legends
        # each block has its own place inside of the panels
        place isa Tuple && append!(page, [(main, column) => block for (_, block) in layout.content])
    end
    return Makie.SpecApi.GridLayout([page...]; links...)
end


"""
    draw_ggplot(plot, size)

Draw a plot, or several plots, as a Makie figure. `size` is a tuple with the width and height in pixels.
"""
draw_ggplot(plot::GGPlot) = Makie.plot(as_GridLayout(remember_plot(plot)), figure=(; figure_options(plot)...))
draw_ggplot(plot::GGPlot, size::Tuple) = Makie.plot(as_GridLayout(remember_plot(plot)), figure=(; figure_options(plot)..., size=size))
draw_ggplot(plot_grid::GGPlotGrid) = Makie.plot(remember_plot(plot_grid).grid, figure=(; figure_options(plot_grid)...))
draw_ggplot(plot_grid::GGPlotGrid, size::Tuple) = Makie.plot(remember_plot(plot_grid).grid, figure=(; figure_options(plot_grid)..., size=size))
