# where box plots and violins are, for geoms that summarize the values at each place on the x-axis

# Makie's `orientation = :horizontal` puts the x aesthetic on the vertical axis. Here, that is the same as
# exchanging x and y in the plot
function turn_layers(plot::GGPlot)
    turned = map(plot.geoms) do geom
        geom.args["geom_name"] in _category_geoms && Symbol(get(geom.args, "orientation", "")) == :horizontal || return false
        data = isnothing(geom.data) ? plot.data : geom.data
        mapping = merge(plot.default_aes, geom.aes)
        haskey(mapping, :y) || return false
        haskey(mapping, :x) || return true
        return _is_discrete(evaluate_aes(mapping[:x], data)) || !_is_discrete(evaluate_aes(mapping[:y], data))
    end
    any(turned) || return plot
    everything = all(turned)
    geoms = map(zip(plot.geoms, turned)) do (geom, is_turned)
        is_turned || return geom
        mapping = everything ? geom.aes : merge(plot.default_aes, geom.aes)
        args = merge(geom.args, Dict("orientation" => "y"))
        everything || (args["inherit_aes"] = false)
        Geom(swap_aes(mapping), args, geom.required_aes, geom.special_aes, geom.data, geom.visual, geom.axis_options,
            geom.pre_function, geom.post_function, geom.grouping_aes)
    end
    options = plot.axis_options
    if everything
        opt = copy(options.opt)
        titles = Dict(k => haskey(plot.default_aes, k) ? aes_title(plot.default_aes[k], k) : nothing for k in (:x, :y))
        if get(opt, :xlabel, nothing) == titles[:x] && get(opt, :ylabel, nothing) == titles[:y]
            x, y = pop!(opt, :xlabel, nothing), pop!(opt, :ylabel, nothing)
            isnothing(x) || (opt[:ylabel] = x)
            isnothing(y) || (opt[:xlabel] = y)
        end
        options = AxisOptions(opt, options.palette, options.legend_options)
    end
    return GGPlot(geoms, everything ? swap_aes(plot.default_aes) : plot.default_aes, plot.data, options, plot.theme, plot.facet_options)
end

# a plot of a single variable has one box
function handle_boxes(aes_dict, args_dict, required_aes, plot_data)
    if !haskey(aes_dict, :x) && haskey(aes_dict, :y)
        aes_dict[:x] = source_columns(aes_dict[:y])[1] => (v -> fill("", length(v)))
    end
    return (aes_dict, args_dict, required_aes, plot_data)
end

"""
Internal function. The places of the boxes or violins in a facet: a vector with, for each of them, the numbers of its rows,
its center and its width. Every combination of a group and a value of x has its own box, unless there is a `group` aesthetic
and x is continuous.
"""
function box_places!(plot_data, aes_dict, args_dict; padding=0.03)
    continuous = !_is_discrete(plot_data.x)
    discrete_to_position!(plot_data, :x, get!(args_dict, :axis_options, Dict{Symbol,Any}()))
    plot_data.x = Float64.(plot_data.x)
    gap = pop!(args_dict, :gap, nothing)
    width = pop!(args_dict, :width, nothing)
    step = args_dict[:data_resolution][:x]
    # ggplot2 gives the width of a box without a gap
    full = isnothing(width) ? step * (1 - something(gap, 0.2)) : width * (1 - something(gap, 0))

    by_x = !(continuous && haskey(aes_dict, :group))
    keys_ = by_x ? collect(zip(plot_data.x, plot_data.group)) : [(0.0, g) for g in plot_data.group]
    rows = Dict{Any,Vector{Int}}()
    foreach(((i, k),) -> push!(get!(rows, k, Int[]), i), enumerate(keys_))
    codes = group_codes(plot_data)
    boxes = sort(collect(values(rows)); by=r -> (plot_data.x[r[1]], codes[r[1]]))
    padding = pop!(args_dict, :dodge_padding, pop!(args_dict, :dodge_gap, padding))

    position = string(get(args_dict, :position, "dodge"))
    position in ("dodge", "identity", "none") || throw(ArgumentError("$(args_dict[:geom_name]) can't have the position \"$position\"."))
    if !by_x
        return map(boxes) do r
            lo, hi = extrema(plot_data.x[r])
            (rows=r, center=(lo + hi) / 2, width=isnothing(width) && hi > lo ? 0.9 * (hi - lo) : full)
        end
    end
    firsts = first.(boxes)
    centers = plot_data.x[firsts]
    position == "dodge" || return [(rows=r, center=c, width=full) for (r, c) in zip(boxes, centers)]
    options = Dict{Any,Any}(string(k) => args_dict[k] for k in (:dodge_preserve, :position_reverse) if haskey(args_dict, k))
    k, n = dodge_places(DataFrame(x=centers), centers, codes[firsts], options)
    total = get(args_dict, :dodge_width, full)
    return map(eachindex(boxes)) do i
        width = n[i] == 1 ? full : full / n[i] * (1 - padding)
        (rows=boxes[i], center=centers[i] + total * ((k[i] - 0.5) / n[i] - 0.5), width=width)
    end
end

# the columns with one value for every box
function box_constants(plot_data, rows)
    cols = setdiff(propertynames(plot_data), [:x, :y, :weight, :group])
    return Dict{Symbol,Any}(c => plot_data[rows[1], c] for c in cols if allequal(isequal(plot_data[rows[1], c]).(plot_data[rows, c])) && isequal(plot_data[rows[1], c], plot_data[rows[end], c]))
end

function white_boxes!(args_dict, plot_data)
    default_outline!(args_dict, plot_data)
    get!(args_dict, :default_fill, RGBA(1, 1, 1, 1))
    return args_dict
end

"""
Internal function. The outlines of violins: the values, and half the width at each of them.
"""
function violin_shapes(plot_data, args_dict, places)
    n, trim, options = density_options!(args_dict)
    limits = pop!(args_dict, :datalimits, nothing)
    scale = string(pop!(args_dict, :scale, "area"))
    scale in ("area", "count", "width") ||
        throw(ArgumentError("scale should be \"area\", \"count\" or \"width\", not \"$scale\""))
    f, inverse = scale_functions(args_dict, :y)
    shapes = map(places) do p
        d = on_scale(DataFrame(y=plot_data.y[p.rows], weight=row_weights(plot_data)[p.rows]), :y, f)
        y = Float64.(d.y)
        # a density needs more than one value
        length(unique(y)) < 2 && return nothing
        lo, hi = extrema(y)
        if !something(trim, limits !== (-Inf, Inf))
            h = density_bandwidth(y, options.bw) * options.adjust
            lo, hi = lo - 3h, hi + 3h
        end
        if !isnothing(limits)
            a, b = limits isa Function ? limits(y) : limits
            lo, hi = max(lo, a), min(hi, b)
        end
        at = collect(range(max(lo, options.bounds[1]), min(hi, options.bounds[2]); length=n))
        (at=at, density=density_at(y, d.weight, at; options...), y=y, weight=d.weight)
    end
    if any(isnothing, shapes)
        @warn "Violins of fewer than two different values are not drawn."
        keep = findall(!isnothing, shapes)
        places, shapes = places[keep], shapes[keep]
    end
    isempty(shapes) && return places, []
    highest, most = maximum(maximum(s.density) for s in shapes), maximum(length(s.y) for s in shapes)
    return places, map(zip(places, shapes)) do (p, s)
        top = maximum(s.density)
        size = scale == "area" ? 1 / highest : scale == "width" ? 1 / top : length(s.y) / most / top
        (at=inverse.(s.at), half=s.density .* size .* p.width ./ 2, y=inverse.(s.y), weight=s.weight)
    end
end

violin_side(d, args_dict) = Symbol(get(d, :side, get(args_dict, :side, :both)))

function compute_violin(aes_dict, args_dict, required_aes, plot_data)
    white_boxes!(args_dict, plot_data)
    places, shapes = violin_shapes(plot_data, args_dict, box_places!(plot_data, aes_dict, args_dict))
    out = map(zip(places, shapes)) do (p, s)
        d = box_constants(plot_data, p.rows)
        side = violin_side(d, args_dict)
        left = side == :right ? fill(p.center, length(s.at)) : p.center .- s.half
        right = side == :left ? fill(p.center, length(s.at)) : p.center .+ s.half
        outline = Point2f.([left; reverse(right)], [s.at; reverse(s.at)])
        DataFrame(merge(d, Dict{Symbol,Any}(:points => [Makie.Polygon(outline)], :group => p.rows[1], :n => length(s.y))))
    end
    delete!(args_dict, :side)
    return (aes_dict, args_dict, ["points"], isempty(out) ? DataFrame(points=Makie.Polygon[], group=Int[]) : reduce(vcat, out))
end

weighted_quantile(y, w, q) = allequal(w) ? quantile(y, q) : quantile(y, Makie.StatsBase.weights(w), q)

# lines from one side of a violin to the other
function compute_violin_quantiles(aes_dict, args_dict, required_aes, plot_data)
    quantiles = pop!(args_dict, :quantiles)
    places, shapes = violin_shapes(plot_data, args_dict, box_places!(plot_data, aes_dict, args_dict))
    out = DataFrame[]
    for (p, s) in zip(places, shapes)
        d = box_constants(plot_data, p.rows)
        side = violin_side(d, args_dict)
        for q in quantiles
            v = weighted_quantile(s.y, s.weight, q)
            i = clamp(searchsortedfirst(s.at, v), 2, length(s.at))
            half = s.half[i-1] + (s.half[i] - s.half[i-1]) * clamp((v - s.at[i-1]) / (s.at[i] - s.at[i-1]), 0, 1)
            push!(out, DataFrame(merge(d, Dict{Symbol,Any}(:group => p.rows[1], :y => v,
                :x => [side == :right ? p.center : p.center - half, side == :left ? p.center : p.center + half]))))
        end
    end
    delete!(args_dict, :side)
    return (aes_dict, args_dict, ["x", "y"], isempty(out) ? DataFrame(x=Float64[], y=Float64[], group=Int[]) : reduce(vcat, out))
end

const _boxplot_names = Dict("notch" => "show_notch", "outliers" => "show_outliers", "coef" => "range", "staplewidth" => "whiskerwidth",
    "outlier_color" => "outliercolor", "outlier_colour" => "outliercolor", "outlier_shape" => "marker", "outlier_size" => "markersize",
    "outlier_stroke" => "outlierstrokewidth", "median_color" => "mediancolor", "median_colour" => "mediancolor",
    "median_linewidth" => "medianlinewidth", "median_linetype" => "medianlinestyle", "whisker_color" => "whiskercolor",
    "whisker_colour" => "whiskercolor", "whisker_linewidth" => "whiskerlinewidth", "whisker_linetype" => "whiskerlinestyle")

function handle_boxplot(aes_dict, args_dict, required_aes, plot_data)
    for (name, makie_name) in _boxplot_names
        haskey(args_dict, name) || continue
        value = pop!(args_dict, name)
        if name == "outlier_shape" && isnothing(value)
            args_dict["show_outliers"] = false
            continue
        end
        args_dict[makie_name] = makie_name == "marker" ? to_marker(value) : endswith(makie_name, "linestyle") ? to_linestyle(value) : value
    end
    return handle_boxes(aes_dict, args_dict, required_aes, plot_data)
end

function compute_boxplot(aes_dict, args_dict, required_aes, plot_data)
    white_boxes!(args_dict, plot_data)
    places = box_places!(plot_data, aes_dict, args_dict)
    vary = pop!(args_dict, :varwidth, false)
    most = maximum(length(p.rows) for p in places)
    plot_data.width = zeros(nrow(plot_data))
    plot_data.group = Vector{Any}(plot_data.group)
    weights = row_weights(plot_data)
    for k in (:ymin, :lower, :middle, :upper, :ymax, :notchlower, :notchupper)
        plot_data[!, k] = zeros(nrow(plot_data))
    end
    f, inverse = scale_functions(args_dict, :y)
    for p in places
        d = on_scale(DataFrame(y=plot_data.y[p.rows], weight=weights[p.rows]), :y, f)
        nrow(d) == 0 && continue
        y = Float64.(d.y)
        q1, q2, q3 = (weighted_quantile(y, d.weight, q) for q in (0.25, 0.5, 0.75))
        reach = get(args_dict, :range, 1.5) * (q3 - q1)
        inside = reach == 0 ? y : filter(v -> q1 - reach <= v <= q3 + reach, y)
        notch = 1.58 * (q3 - q1) / sqrt(length(y))
        for (k, v) in (:ymin => minimum(inside), :lower => q1, :middle => q2, :upper => q3, :ymax => maximum(inside),
            :notchlower => q2 - notch, :notchupper => q2 + notch)
            plot_data[p.rows, k] .= inverse(v)
        end
        plot_data.x[p.rows] .= p.center
        plot_data.width[p.rows] .= p.width * (vary ? sqrt(length(p.rows) / most) : 1)
        plot_data.group[p.rows] .= p.rows[1]
    end
    hasproperty(plot_data, :weight) && (plot_data.weights = Float64.(plot_data.weight))
    args_dict[:position] = "identity"
    args_dict[:makie_options] = merge(get(args_dict, :makie_options, Dict{Symbol,Any}()), Dict{Symbol,Any}(:gap => 0))
    return (aes_dict, args_dict, ["x", "y"], select!(plot_data, Not(intersect([:dodge], propertynames(plot_data)))))
end

"""
Internal function. The polygon, lines and points of a boxplot. Its statistics are calculated on the scale `f`.
"""
function box_shapes(l::LayerSpec, f=identity, inverse=identity)
    k = l.kwargs
    one(name, default) = (v = get(k, name, default); v isa AbstractVector ? first(v) : v)
    horizontal = Symbol(one(:orientation, :vertical)) == :horizontal
    weights = get(k, :weights, nothing)
    weights isa AbstractVector || (weights = ones(length(l.args[2])))
    d = on_scale(DataFrame(y=l.args[2], weight=weights), :y, f)
    nrow(d) == 0 && return LayerSpec[]
    y = Float64.(d.y)
    q1, q2, q3 = (weighted_quantile(y, d.weight, q) for q in (0.25, 0.5, 0.75))
    reach = one(:range, 1.5) * (q3 - q1)
    inside = reach == 0 ? y : filter(v -> q1 - reach <= v <= q3 + reach, y)
    outside = reach == 0 ? Float64[] : filter(v -> !(q1 - reach <= v <= q3 + reach), y)
    center = Float64(first(l.args[1]))
    width = one(:width, 0.8)
    half = (width isa Real ? width : 0.8) * (1 - one(:gap, 0)) / 2
    place(a, b) = horizontal ? Point2d(inverse(b), a) : Point2d(a, inverse(b))
    notched = one(:show_notch, false)
    notch, waist = 1.58 * (q3 - q1) / sqrt(length(y)), notched ? half * one(:notchwidth, 0.5) : half
    left, right = center - half, center + half
    corners = [(left, q1), (right, q1), (right, q3), (left, q3)]
    notched && (corners = [(left, q1), (right, q1), (right, q2 - notch), (center + waist, q2), (right, q2 + notch), (right, q3),
        (left, q3), (left, q2 + notch), (center - waist, q2), (left, q2 - notch)])
    staple = one(:whiskerwidth, 0)
    staple = half * (staple isa Real ? staple : 1)
    lines = [(center, q1), (center, minimum(inside)), (center, q3), (center, maximum(inside))]
    staple > 0 && append!(lines, [(center + s * staple, v) for v in extrema(inside) for s in (-1, 1)])

    dark = one(:strokecolor, RGBA(0, 0, 0, 1))
    options(ps...) = Dict{Symbol,Any}(name => value for (name, value) in ps if !isnothing(value))
    segments(points, k) = (at = [place(p...) for p in points]; LayerSpec(:LineSegments, Any[first.(at), last.(at)], k))
    out = [LayerSpec(:Poly, Any[[Makie.Polygon([place(p...) for p in corners])]], options(:color => one(:color, RGBA(1, 1, 1, 1)), :strokecolor => dark,
            :strokewidth => one(:strokewidth, 1))),
        segments(lines, options(:color => one(:whiskercolor, dark), :linewidth => one(:whiskerlinewidth, 1), :linestyle => get(k, :whiskerlinestyle, nothing)))]
    one(:show_median, true) && push!(out, segments([(center - waist, q2), (center + waist, q2)],
        options(:color => one(:mediancolor, dark), :linewidth => one(:medianlinewidth, 2), :linestyle => get(k, :medianlinestyle, nothing))))
    if one(:show_outliers, true) && !isempty(outside)
        at = [place(center, v) for v in outside]
        push!(out, LayerSpec(:Scatter, Any[first.(at), last.(at)], options(:color => one(:outliercolor, dark), (name => one(name, nothing) for name in (:marker, :markersize))...,
            :strokecolor => one(:outlierstrokecolor, nothing), :strokewidth => one(:outlierstrokewidth, nothing))))
    end
    return out
end

# all lines of a box have the color of its outline, unless they have their own
function complete_boxplot!(options)
    # there is no need for weights that are all the same
    get(options, :weights, []) isa AbstractVector || delete!(options, :weights)
    line = get(options, :strokecolor, RGB(0, 0, 0))
    for k in (:whiskercolor, :mediancolor, :outliercolor)
        get!(options, k, line)
    end
    alpha = pop!(options, :outlier_alpha, nothing)
    isnothing(alpha) || (options[:outliercolor] = RGBA(RGB(Makie.to_color(options[:outliercolor])), alpha))
    if haskey(options, :strokewidth)
        get!(options, :whiskerlinewidth, options[:strokewidth])
        get!(options, :medianlinewidth, 2 * options[:strokewidth])
    end
    return options
end
