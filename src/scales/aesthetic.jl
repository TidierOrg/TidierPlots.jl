# Scales that turn values into something other than a position: colors, shapes, line types, sizes,
# line widths and alpha. All of them are a `Dict` of options with a `:type`, from which a function
# (the lookup) is built that turns a column of data into what is drawn.
#
# - "continuous": a number is a position between the limits, and `ramp` turns that into a value
# - "binned": the same, for the bin that the number is in
# - "discrete" and "manual": every category has one of the values of `pick`
# - "identity": the data are the values

const _scale_attributes = Dict{String,Symbol}("color" => :color, "fill" => :fill, "shape" => :marker,
    "linetype" => :linestyle, "size" => :markersize, "linewidth" => :linewidth, "alpha" => :alpha)

const _missing_color = RGB(0.5, 0.5, 0.5)

is_missing(x) = ismissing(x) || (x isa AbstractFloat && isnan(x))

# how categories are written, also when they are given in a Dict: 4, 4.0 and "4" are the same
scale_key(x) = _legend_label(x)

as_categories(input::CategoricalArray) = input
as_categories(input) = CategoricalArray(_is_date(input) ? map(x -> ismissing(x) ? x : string(x), input) : input)

is_dict(x) = x isa AbstractDict || (x isa AbstractVector && !isempty(x) && all(p -> p isa Pair, x)) || x isa Pair
to_dict(x) = Dict{String,Any}(scale_key(k) => v for (k, v) in (x isa Pair ? [x] : pairs_of(x)))
pairs_of(x::AbstractDict) = collect(pairs(x))
pairs_of(x) = x

# what is drawn for values that are missing or not part of the scale. Rows with `missing` are not drawn
function missing_value(options::Dict)
    get(options, :na_translate, true) || return missing
    is_color_scale = get(options, :scale, "color") in ("color", "fill")
    na = get(options, :na_value, is_color_scale ? _missing_color : missing)
    isnothing(na) && return missing
    return ismissing(na) ? na : parse_value(get(options, :scale, "color"), na)
end

function parse_value(scale, value)
    scale in ("color", "fill") && return value isa Colorant ? value : parse(Colors.RGBA, string(value))
    scale == "shape" && return to_marker(value)
    scale == "linetype" && return to_linestyle(value)
    return value
end

narrow(v) = identity.(v)

"""
Internal function. What the scales of a plot have to know about all of its layers: for each aesthetic that is used by more than one of
them, the categories, or the range of the numbers.
"""
function shared_domains(plot::GGPlot)
    found = Dict{Symbol,Vector{Any}}()
    for geom in plot.geoms
        data = isnothing(geom.data) ? plot.data : geom.data
        isnothing(data) && continue
        aes = get(geom.args, "inherit_aes", true) ? merge(plot.default_aes, geom.aes) : geom.aes
        for (k, mapping) in aes
            haskey(_scale_names, k) && !(last(mapping) isa Union{AfterStat,AfterScale,FromTheme}) &&
                all(c -> hasproperty(data, c), source_columns(mapping)) || continue
            push!(get!(found, _scale_names[k], Any[]), evaluate_aes(mapping, data))
        end
    end
    domains = Dict{Symbol,Vector{Any}}()
    for (k, columns) in found
        length(columns) > 1 || continue
        texts = [v for v in columns if _is_discrete(v)]
        if isempty(texts)
            numbers = [date_number(x) for v in columns for x in v if !is_missing(x) && (x isa Dates.TimeType || (x isa Real && isfinite(x)))]
            isempty(numbers) || (domains[k] = Any[extrema(numbers)...])
        elseif length(texts) == length(columns)
            domain = unique(reduce(vcat, [used_levels(v, false) for v in texts]))
            all(v -> !(v isa CategoricalArray) && nonmissingtype(eltype(v)) <: AbstractString, texts) && sort!(domain)
            domains[k] = domain
        end
    end
    return domains
end

function discrete_lookup(options::Dict, pick)
    scale = get(options, :scale, "color")

    function lookup(input::AbstractVector)
        nonmissingtype(eltype(input)) <: Colorant && nonmissingtype(eltype(input)) !== Union{} && return input
        na = missing_value(options)
        cats = as_categories(input)
        own = scale_key.(levels(cats))
        # the categories of all layers have a place, so that they look the same in each of them
        found = union(get(options, :domain, String[]), own, scale_key.(get(options, :include, [])))
        values = get(options, :values, nothing)
        if !isnothing(values) && is_dict(values)
            table = Dict{String,Any}(k => parse_value(scale, v) for (k, v) in to_dict(values))
            limits = get(options, :limits, nothing)
            isnothing(limits) || filter!(p -> p.first in scale_key.(collect(limits)), table)
        else
            domain = scale_key.(collect(something(get(options, :limits, nothing), found)))
            picked = pick(length(domain))
            table = Dict{String,Any}(zip(domain, picked))
            used = isempty(cats) ? String[] : unique(own[c] for c in skipmissing(levelcode.(cats)))
            lacking = [k for k in used if k in domain && !haskey(table, k)]
            isempty(lacking) || throw(ArgumentError(
                "Too many unique values for $scale scale. Choose a different scale or give more values. ($(length(used)) values, $(length(picked)) available)"))
        end
        by_level = Any[get(table, k, na) for k in own]
        return narrow(Any[ismissing(c) ? na : by_level[c] for c in levelcode.(cats)])
    end
    lookup(input::Colorant) = input
    lookup(input::Real) = (values = pick(max(1, round(Int, input))); values[round(Int, input)])
    return lookup
end

function numeric_limits(options::Dict, values)
    limits = get(options, :limits, nothing)
    (isnothing(limits) || any(isnothing, limits)) || return limits
    known = filter(x -> !is_missing(x) && isfinite(x), collect(values))
    append!(known, date_number.(get(options, :include, [])))
    data = isempty(known) ? (0.0, 1.0) : extrema(known)
    return isnothing(limits) ? data : (something(limits[1], data[1]), something(limits[2], data[2]))
end

scale_transformation(options::Dict) =
    to_transformation(something(get(options, :transform, nothing), get(options, :trans, nothing), identity))

function continuous_lookup(options::Dict, ramp)
    function lookup(input::AbstractVector)
        _is_discrete(input) && throw(ArgumentError(
            "A continuous $(get(options, :scale, "color")) scale can't be used for categories. Use a discrete or manual scale."))
        na, f = missing_value(options), scale_transformation(options)
        censor = Symbol(get(options, :oob, :squish)) == :censor
        limits = numeric_limits(options, input)
        lo, hi = f.(limits)
        function position(x)
            haskey(options, :midpoint) || return rescale(f(x), (lo, hi))
            # diverging: the middle color sits at the midpoint
            mid = f(options[:midpoint])
            reach = max(abs(hi - mid), abs(lo - mid))
            return 0.5 + (f(x) - mid) / (reach == 0 ? 1 : 2reach)
        end
        return narrow(Any[(is_missing(x) || (censor && !(minimum(limits) <= x <= maximum(limits)))) ? na :
                          ramp(clamp(position(x), 0, 1)) for x in input])
    end
    lookup(input::Real) = only(lookup([input]))
    return lookup
end

# about `n` round numbers between `lo` and `hi`
function round_breaks(lo, hi, n)
    lo < hi || return [float(lo)]
    size = floor(Int, log10((hi - lo) / n))
    within(step) = ceil(Int, lo / step - 1e-9):floor(Int, hi / step + 1e-9)
    steps = [m * 10.0^k for k in size-1:size+1 for m in (1, 2, 2.5, 5)]
    step = argmin(s -> abs(length(within(s)) - n), steps)
    return [round(i * step; sigdigits=12) for i in within(step)]
end

"""
Internal function. The numbers that are shown in the legend or colorbar of a continuous scale, and
the places where the bins of a binned scale meet.
"""
function scale_breaks(options::Dict, limits)
    lo, hi = Float64.(minmax(limits...))
    breaks = get(options, :breaks, nothing)
    if haskey(options, :dates) && (breaks isa Period || !haskey(options, :breaks))
        ticks = DateTicks(nothing, get(options, :n_breaks, 5), options[:dates], breaks)
        breaks = date_number.(date_breaks(ticks, number_date(lo), number_date(hi)))
    elseif breaks isa Function
        breaks = breaks([lo, hi])
    elseif isnothing(breaks)
        haskey(options, :breaks) && return Float64[]
        lo == hi && return [lo]
        f = scale_transformation(options)
        n = get(options, :n_breaks, 5)
        breaks = f === identity ? round_breaks(lo, hi, n) : Makie.inverse_transform(f).(round_breaks(f(lo), f(hi), n))
    end
    return Float64[b for b in breaks if lo - 1e-9 <= b <= hi + 1e-9]
end

function scale_bins(options::Dict, limits)
    lo, hi = Float64.(minmax(limits...))
    return unique(vcat(lo, sort(filter(b -> lo < b < hi, scale_breaks(options, limits))), hi))
end

function binned_lookup(options::Dict, ramp, pick)
    function lookup(input::AbstractVector)
        na = missing_value(options)
        limits = numeric_limits(options, input)
        edges = scale_bins(options, limits)
        n = max(length(edges) - 1, 1)
        values = if isnothing(ramp)
            pick(n)
        elseif haskey(options, :midpoint)
            continuous_lookup(merge(options, Dict(:limits => limits)), ramp)([(edges[i] + edges[i+1]) / 2 for i in 1:n])
        else
            ramp.(n == 1 ? [0.5] : collect(range(0, 1; length=n)))
        end
        length(values) < n && throw(ArgumentError("Too many bins for the $(options[:scale]) scale. ($n bins, $(length(values)) values)"))
        return narrow(Any[is_missing(x) ? na : values[clamp(searchsortedfirst(edges, x) - 1, 1, n)] for x in input])
    end
    lookup(input::Real) = only(lookup([input]))
    return lookup
end

function identity_lookup(options::Dict)
    scale = options[:scale]
    return function (input)
        na = missing_value(options)
        return narrow(Any[is_missing(x) ? na : parse_value(scale, x isa CategoricalValue ? unwrap(x) : x) for x in input])
    end
end

const _default_ranges = Dict("size" => (5, 20), "linewidth" => (1, 5), "alpha" => (0.1, 1))

"""
Internal function. The lookup of a scale, which turns a column of data into what is drawn.
"""
function build_lookup(options::Dict)
    scale, type = get(options, :scale, "color"), string(get(options, :type, "discrete"))
    haskey(_scale_attributes, scale) || throw(ArgumentError("Unrecognized scale: $scale"))
    type == "identity" && return identity_lookup(options)
    if haskey(options, :oob) && !(Symbol(options[:oob]) in (:squish, :censor))
        throw(ArgumentError("oob should be \"squish\" or \"censor\" in this scale, not \"$(options[:oob])\""))
    end

    if type == "manual" && !is_dict(options[:values])
        given = Any[parse_value(scale, v) for v in options[:values]]
        isempty(given) && throw(ArgumentError("A manual scale needs `values`."))
        # colors are used again when there are not enough of them
        pick = scale in ("color", "fill") ? (n -> given[mod1.(1:n, length(given))]) : Returns(given)
        return discrete_lookup(options, pick)
    elseif type == "manual"
        return discrete_lookup(options, Returns([]))
    end

    if scale in ("color", "fill")
        ramp, pick = color_functions(options)
    elseif scale in ("shape", "linetype")
        given = get(options, :values, [])
        defaults = scale == "linetype" ? _default_linetypes :
                   get(options, :solid, true) ? _default_shapes : _hollow_shapes
        list = isempty(given) ? defaults : is_dict(given) ? given : Any[parse_value(scale, v) for v in given]
        ramp, pick = nothing, Returns(list)
        type == "continuous" && throw(ArgumentError("A continuous variable can't be mapped to $scale."))
    else
        lo, hi = get(options, :range, _default_ranges[scale])
        # the area of a point follows its value, as in ggplot2
        ramp = get(options, :area, scale == "size") ? (t -> lo + (hi - lo) * sqrt(t)) : (t -> lo + (hi - lo) * t)
        pick = n -> ramp.(n == 1 ? [1.0] : collect(range(0, 1; length=n)))
    end
    type == "continuous" && return continuous_lookup(options, ramp)
    type == "binned" && return binned_lookup(options, ramp, pick)
    return discrete_lookup(options, pick)
end

"""
Internal function. The `AxisOptions` with one scale. `options[:build]` makes the lookup again when
other parts of the plot, such as `lims`, have changed the options.
"""
function aesthetic_scale(options::Dict)
    options = Dict{Symbol,Any}(options)
    options[:build] = build_lookup
    options[:lookup] = build_lookup(options)
    haskey(options, :guide) && merge!(options, guide_entry(options[:guide]))
    get(options, :type, "") == "identity" && get!(options, :guide, :none)
    attribute = _scale_attributes[options[:scale]]
    return AxisOptions(Dict(), Dict(attribute => options[:lookup]), Dict(attribute => options))
end

const _guide_options = [:name, :guide, :limits, :na_value]
const _discrete_options = [_guide_options; :na_translate; :breaks; :labels]
const _continuous_options = [_guide_options; :breaks; :n_breaks; :labels; :oob; :trans; :transform]

known_options(type) = type in ("continuous", "binned") ? _continuous_options :
                      type == "identity" ? [:name, :guide, :na_value] : _discrete_options

"""
Internal function. Makes a scale. Arguments without a name are its values, except for a single one
that is not a value according to `isvalue`, which is the name of the scale.
"""
function aesthetic_scale_template(scale, type; known=Symbol[], isvalue=Returns(false), defaults...)
    known = [known_options(type); known]
    function options(args; kwargs...)
        args_dict = Dict{Symbol,Any}(kwargs)
        check_scale_args("The $scale scale", keys(args_dict), known)
        if length(args) == 1 && (haskey(args_dict, :values) || haskey(args_dict, :palette) || !isvalue(only(args)))
            args_dict[:name] = only(args)
            args = ()
        end
        length(args) > 1 && !(:values in known) &&
            throw(ArgumentError("Only the name of a scale can be given without a keyword."))
        get!(() -> length(args) == 1 && only(args) isa AbstractDict ? only(args) : Any[args...], args_dict, :values)
        args_dict = merge(Dict{Symbol,Any}(defaults), args_dict)
        args_dict[:scale], args_dict[:type] = scale, type
        return aesthetic_scale(args_dict)
    end
    scale_function(args...; kwargs...) = options(args; kwargs...)
    scale_function(plot::GGPlot, args...; kwargs...) = plot + options(args; kwargs...)
    return scale_function
end

@testitem "scales are shared by layers" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    colors(p) = [Makie.to_color.(q.kwargs[:color]) for q in find_axis(TidierPlots.as_GridLayout(p)).plots]
    one(v) = v isa AbstractVector ? v : [v]
    a, b = DataFrame(x=[1, 2], g=["b", "c"], v=[0.0, 5]), DataFrame(x=[1, 2], g=["a", "b"], v=[5.0, 10])
    p = ggplot(a, @aes(x, x, color = g)) + geom_point()
    first_, second = one.(colors(p + geom_point(b, @aes(x, x, color = g))))
    alone = one(only(colors(ggplot(DataFrame(x=1:3, g=["a", "b", "c"]), @aes(x, x, color = g)) + geom_point())))
    @test first_ == alone[2:3] && second == alone[1:2]
    q = ggplot(a, @aes(x, x, color = v)) + geom_point() + geom_point(b, @aes(x, x, color = v))
    low, high = colors(q)
    @test low[2] == high[1] && low[1] != high[1]
end
