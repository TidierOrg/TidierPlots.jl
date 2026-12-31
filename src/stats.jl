# calculations that are shared by several geoms. The ones that start with `stat_` run after the
# aesthetics have been evaluated, once for every facet

# a number for each row that identifies its group, in the order of the levels of the variables
# that form the groups
function group_codes(df::DataFrame)
    cols = [c for c in propertynames(df)
            if !(c in vcat(_x_positions, _y_positions, [:group, :facet, :text, :points])) && _is_discrete(df[!, c])]
    level(v) = v isa CategoricalArray ? levelcode.(v) : levelcode.(CategoricalArray(v))
    keys = isempty(cols) ? string.(df.group) : collect(zip((level(df[!, c]) for c in cols)...))
    order = Dict(k => i for (i, k) in enumerate(sort(unique(keys))))
    return [order[k] for k in keys]
end

"""
Internal function. The transformation of an axis and its inverse, for statistics that are calculated on the scale.
"""
function scale_functions(args_dict, axis)
    f = get(get(args_dict, :scales, Dict()), axis, identity)
    inverse = Makie.inverse_transform(f)
    return isnothing(inverse) || f === identity ? (identity, identity) : (f, inverse)
end

# the data with a column on the scale of its axis, without the values that the scale does not have
function on_scale(plot_data, col, f)
    f === identity && return plot_data
    values = map(plot_data[!, col]) do v
        try
            Float64(f(v))
        catch e
            e isa DomainError ? NaN : rethrow()
        end
    end
    keep = isfinite.(values)
    if !all(keep)
        n = count(!, keep)
        @warn "Removed $n row$(n == 1 ? "" : "s") with values that are not on the scale of the $col axis."
    end
    plot_data = plot_data[keep, :]
    plot_data[!, col] = values[keep]
    return plot_data
end

"""
Internal function. The edges of the bins of a histogram that covers `range`.
"""
function bin_edges(range; bins=nothing, binwidth=nothing, center=nothing, boundary=nothing)
    lo, hi = Float64.(range)
    bins isa AbstractVector && return collect(Float64, bins)
    if isnothing(binwidth)
        lo == hi && return [lo - 0.5, hi + 0.5]
        n = isnothing(bins) ? 15 : Int(bins)
        if isnothing(center) && isnothing(boundary)
            return collect(Base.range(lo, hi; length=n + 1))
        end
        # one more bin than needed, so that the bins can be moved to the boundary
        binwidth = (hi - lo) / max(n - 1, 1)
    end
    w = Float64(binwidth)
    w > 0 || throw(ArgumentError("binwidth should be larger than zero."))
    boundary = !isnothing(center) ? center - w / 2 : isnothing(boundary) ? w / 2 : boundary
    start = boundary + floor((lo - boundary) / w + 1e-8) * w
    n = max(1, ceil(Int, (hi - start) / w - 1e-8))
    return [start + i * w for i in 0:n]
end

"""
Internal function. The number of the bin that each value is in, or 0 if it is outside of all bins.
Bins include their left edge, or their right edge if `closed` is "right".
"""
function bin_index(v, edges, closed="left")
    tol = 1e-8 * minimum(diff(edges))
    n = length(edges) - 1
    return map(v) do x
        (x < edges[1] - tol || x > edges[end] + tol) && return 0
        i = closed == "right" ? searchsortedfirst(edges, x - tol) - 1 : searchsortedlast(edges, x + tol)
        return clamp(i, 1, n)
    end
end

const _bin_options = [:breaks, :bins, :binwidth, :center, :boundary, :closed, :normalization]

# counts in each bin for every group: one row for each group and bin
function bin_groups(args_dict, plot_data, range)
    opts = Dict(k => pop!(args_dict, k, nothing) for k in _bin_options)
    # bins are equally wide on the scale of the axis
    f, inverse = scale_functions(args_dict, :x)
    if f !== identity
        plot_data = on_scale(plot_data, :x, f)
        range = extrema(plot_data.x)
    end
    bins = something(opts[:breaks], opts[:bins], Some(nothing))
    bins isa Function && (bins = bins(inverse.(range)))
    bins isa AbstractVector && (bins = f.(sort(bins)))
    edges = bin_edges(range; bins=bins, binwidth=opts[:binwidth],
        center=opts[:center], boundary=opts[:boundary])
    shifted = any(!isnothing, (opts[:binwidth], opts[:center], opts[:boundary]))
    closed = something(opts[:closed], shifted ? "right" : "left")
    normalization = Symbol(something(opts[:normalization], :none))
    normalization in (:none, :pdf, :density, :probability) ||
        throw(ArgumentError("normalization should be :none, :pdf, :density or :probability, not :$normalization"))
    codes, weights = group_codes(plot_data), row_weights(plot_data)
    widths = diff(edges)

    out = DataFrame[]
    for code in sort(unique(codes))
        rows = findall(==(code), codes)
        index = bin_index(plot_data.x[rows], edges, string(closed))
        counts = zeros(length(widths))
        for (i, w) in zip(index, weights[rows])
            i > 0 && (counts[i] += w)
        end
        total = sum(counts)
        y = normalization == :none ? counts :
            normalization == :density ? counts ./ widths :
            normalization == :probability ? counts ./ total : counts ./ total ./ widths
        density = counts ./ total ./ widths
        push!(out, DataFrame(
            x=edges[1:end-1] .+ widths ./ 2, y=y, width=widths,
            count=counts, density=density, ncount=counts ./ maximum(counts), ndensity=density ./ maximum(density),
            code=code, group=fill(plot_data.group[first(rows)], length(widths))))
    end
    out = reduce(vcat, out)
    if f !== identity
        lo, hi = inverse.(out.x .- out.width ./ 2), inverse.(out.x .+ out.width ./ 2)
        out.x, out.width = (lo .+ hi) ./ 2, hi .- lo
        edges = inverse.(edges)
    end
    return out, edges
end

function compute_bin(aes_dict, args_dict, required_aes, plot_data)
    out, edges = bin_groups(args_dict, plot_data, args_dict[:data_range][:x])
    position = string(get(args_dict, :position, "stack"))
    if length(unique(out.code)) > 1
        position in ("stack", "fill") && (out.stack = out.code)
        position == "dodge" && (out.dodge = out.code)
    end
    # bars of the same width are drawn with a single number
    w = diff(edges)
    if all(≈(w[1]), w)
        select!(out, Not(:width))
        get!(args_dict, :width, w[1])
    end
    get!(args_dict, :gap, 0)
    get!(args_dict, :dodge_gap, 0)
    args_dict[:merge_groups] = true
    if Symbol(get(args_dict, :direction, :y)) == :x
        args_dict[:value_axis] = :x
    end
    return (aes_dict, args_dict, ["x", "y"], select!(out, Not(:code)))
end

function compute_freqpoly(aes_dict, args_dict, required_aes, plot_data)
    out, edges = bin_groups(args_dict, plot_data, args_dict[:data_range][:x])
    # lines start and end at zero
    first_x, last_x = edges[1] - (edges[2] - edges[1]) / 2, edges[end] + (edges[end] - edges[end-1]) / 2
    out = combine(groupby(out, :group)) do g
        ends = DataFrame(x=vcat(first_x, g.x, last_x))
        for col in (:y, :count, :density, :ncount, :ndensity)
            ends[!, col] = vcat(0.0, g[!, col], 0.0)
        end
        ends
    end
    return (aes_dict, args_dict, ["x", "y"], out)
end

function compute_ecdf_steps(aes_dict, args_dict, required_aes, plot_data)
    lo, hi = args_dict[:data_range][:x]
    pad = pop!(args_dict, :pad, true) ? 0.05 * (hi - lo) : 0
    order = sortperm(plot_data.x)
    x, w = plot_data.x[order], cumsum(row_weights(plot_data)[order])
    at = unique(x)
    y = [w[searchsortedlast(x, v)] / w[end] for v in at]
    out = DataFrame(x=vcat(lo - pad, at, hi + pad), y=vcat(0.0, y, 1.0))
    out.ecdf, out.n = copy(out.y), fill(length(x), nrow(out))
    out.group = fill(first(plot_data.group), nrow(out))
    get!(args_dict, :step, :post)
    return (aes_dict, args_dict, ["x", "y"], out)
end

# the same plotting positions as R
function plotting_positions(n)
    a = n <= 10 ? 3 / 8 : 1 / 2
    return ((1:n) .- a) ./ (n + 1 - 2a)
end

"""
Internal function. A function for the quantiles of the distribution of `geom_qq`. `distribution` is a type of distribution (or its name) with
its parameters in `dparams`, a distribution, or a function.
"""
function quantile_function(distribution, dparams)
    distribution isa Union{AbstractString,Symbol} && (distribution = getproperty(Distributions, Symbol(distribution)))
    parameters = isnothing(dparams) ? () : dparams isa NamedTuple ? values(dparams) : dparams isa Union{Tuple,AbstractVector} ? Tuple(dparams) : (dparams,)
    distribution isa Type{<:Distributions.Distribution} && (distribution = distribution(parameters...))
    distribution isa Distributions.UnivariateDistribution && return p -> quantile(distribution, p)
    distribution isa Function && return p -> distribution(p, parameters...)
    throw(ArgumentError("distribution should be a distribution from Distributions.jl or a function, not $distribution"))
end

function qq_options!(args_dict)
    f = quantile_function(something(pop!(args_dict, :distribution, nothing), Normal()), pop!(args_dict, :dparams, nothing))
    return f, something(pop!(args_dict, :line_p, nothing), (0.25, 0.75)), something(pop!(args_dict, :fullrange, nothing), false)
end

function compute_qq(aes_dict, args_dict, required_aes, plot_data)
    f, _ = qq_options!(args_dict)
    y = sort(Float64.(plot_data.sample))
    out = DataFrame(x=f.(plotting_positions(length(y))), y=y)
    out.sample, out.theoretical = copy(out.y), copy(out.x)
    out.group = fill(first(plot_data.group), nrow(out))
    return (aes_dict, args_dict, ["x", "y"], out)
end

# a line through two quantiles, which are the first and third quartiles by default
function compute_qq_line(aes_dict, args_dict, required_aes, plot_data)
    f, at, fullrange = qq_options!(args_dict)
    length(at) == 2 || throw(ArgumentError("line_p should have two probabilities"))
    y = Float64.(plot_data.sample)
    q = quantile(y, collect(at))
    z = f.(collect(at))
    slope = (q[2] - q[1]) / (z[2] - z[1])
    # as wide as the points of the largest group
    sizes = pop!(args_dict, :group_sizes, length(y))
    n = fullrange ? maximum(sizes) : length(y)
    ends = f.(plotting_positions(n)[[1, end]])
    out = DataFrame(x=ends, y=q[1] .+ slope .* (ends .- z[1]), slope=slope, intercept=q[1] - slope * z[1])
    out.group = fill(first(plot_data.group), 2)
    return (aes_dict, args_dict, ["x", "y"], out)
end

function compute_qq_lines(aes_dict, args_dict, required_aes, plot_data)
    args_dict[:group_sizes] = combine(groupby(plot_data, :group), nrow => :n).n
    return by_group(compute_qq_line)(aes_dict, args_dict, required_aes, plot_data)
end

# number of rows at each location
function compute_sum(aes_dict, args_dict, required_aes, plot_data)
    plot_data = copy(plot_data)
    plot_data.__weight = hasproperty(plot_data, :weight) ? plot_data.weight : ones(Int, nrow(plot_data))
    out = combine(groupby(plot_data, setdiff(propertynames(plot_data), [:weight, :__weight])), :__weight => sum => :markersize)
    out.n = out.markersize
    transform!(groupby(out, intersect([:group], propertynames(out))), :n => (n -> n ./ sum(n)) => :prop)
    return (aes_dict, args_dict, ["x", "y"], out)
end

# stack areas. All groups get a value at every x between their first and last one
function compute_align(aes_dict, args_dict, required_aes, plot_data)
    position = string(get(args_dict, :position, "stack"))
    groups = unique(plot_data.group)
    if length(groups) < 2 || !(position in ("stack", "fill"))
        out = nonmissingtype(eltype(plot_data.x)) <: Number ? sort(plot_data, :x) : plot_data
        return (aes_dict, args_dict, required_aes, out)
    end
    plot_data = discrete_to_position!(copy(plot_data), :x, get!(args_dict, :axis_options, Dict{Symbol,Any}()))
    codes = Dict(zip(plot_data.group, group_codes(plot_data)))
    at = sort(unique(plot_data.x))
    interpolate(d, v) = begin
        k = searchsortedfirst(d.x, v)
        d.x[k] == v && return Float64(d.upper[k])
        return d.upper[k-1] + (d.upper[k] - d.upper[k-1]) * (v - d.x[k-1]) / (d.x[k] - d.x[k-1])
    end
    top = Dict(v => 0.0 for v in at)
    out = DataFrame[]
    # the last group is at the bottom
    for g in sort(groups; by=g -> get(args_dict, :position_reverse, false) ? codes[g] : -codes[g])
        d = sort(plot_data[isequal.(plot_data.group, g), :], :x)
        xs = [v for v in at if first(d.x) <= v <= last(d.x)]
        y = [interpolate(d, v) for v in xs]
        lower = [top[v] for v in xs]
        for (v, h) in zip(xs, y)
            top[v] += h
        end
        part = DataFrame(x=xs, lower=lower, upper=lower .+ y)
        part.group = fill(g, length(xs))
        push!(out, part)
    end
    out = reduce(vcat, out)
    if position == "fill"
        total = [top[v] == 0 ? 1.0 : top[v] for v in out.x]
        out.lower ./= total
        out.upper ./= total
    end
    return (aes_dict, args_dict, required_aes, out)
end

# rectangles from their centers
function _rectangles(x, y, w, h)
    return [Rect2f(a - b / 2, c - d / 2, b, d) for (a, b, c, d) in
            zip(x, w isa AbstractVector ? w : fill(w, length(x)), y, h isa AbstractVector ? h : fill(h, length(y)))]
end

function compute_tile(aes_dict, args_dict, required_aes, plot_data)
    ticks = get!(args_dict, :axis_options, Dict{Symbol,Any}())
    out = discrete_to_position!(copy(plot_data), :x, ticks)
    out = discrete_to_position!(out, :y, ticks)
    function side(name, col)
        hasproperty(out, name) && return out[!, name]
        given = pop!(args_dict, name, nothing)
        return isnothing(given) ? args_dict[:data_resolution][col] : given
    end
    out.points = _rectangles(out.x, out.y, side(:width, :x), side(:height, :y))
    return (aes_dict, args_dict, ["points"], select!(out, Not(intersect([:x, :y, :width, :height], propertynames(out)))))
end

# the same counts as shares, and relative to the highest one
function count_variables!(out)
    out.density = out.count ./ sum(out.count)
    out.ncount = out.count ./ maximum(out.count)
    out.ndensity = out.density ./ maximum(out.density)
    return out
end

function compute_bin_2d(aes_dict, args_dict, required_aes, plot_data)
    bins, binwidth = pop!(args_dict, :bins, 30), pop!(args_dict, :binwidth, nothing)
    each(v, i) = v isa Union{Tuple,AbstractVector} ? v[i] : v
    scales = (scale_functions(args_dict, :x), scale_functions(args_dict, :y))
    plot_data = on_scale(on_scale(plot_data, :x, scales[1][1]), :y, scales[2][1])
    edges = map(enumerate((:x, :y))) do (i, col)
        r = scales[i][1].(args_dict[:data_range][col])
        isnothing(binwidth) ? bin_edges(r; bins=each(bins, i)) : bin_edges(r; binwidth=each(binwidth, i), boundary=0)
    end
    ix = bin_index(plot_data.x, edges[1], isnothing(binwidth) ? "left" : "right")
    iy = bin_index(plot_data.y, edges[2], isnothing(binwidth) ? "left" : "right")
    # the bins are equally wide on the scales
    e, f = scales[1][2].(edges[1]), scales[2][2].(edges[2])
    # with a fill, every group has its own bins, which show the fill instead of the count
    if hasproperty(plot_data, :color) && _is_discrete(plot_data.color)
        cells = unique(DataFrame(i=ix, j=iy, color=plot_data.color, group=plot_data.group))
        cells.points = [Rect2f(e[i], f[j], e[i+1] - e[i], f[j+1] - f[j]) for (i, j) in zip(cells.i, cells.j)]
        return (aes_dict, args_dict, ["points"], select!(cells, Not([:i, :j])))
    end
    weights = hasproperty(plot_data, :weight) ? plot_data.weight : ones(Int, nrow(plot_data))
    counts = Dict{Tuple{Int,Int},eltype(weights)}()
    for (k, w) in zip(zip(ix, iy), weights)
        counts[k] = get(counts, k, 0) + w
    end
    cells = sort(collect(keys(counts)))
    out = DataFrame(
        points=[Rect2f(e[i], f[j], e[i+1] - e[i], f[j+1] - f[j]) for (i, j) in cells],
        color=[counts[k] for k in cells], count=[counts[k] for k in cells], group=1)
    count_variables!(out)
    return (aes_dict, args_dict, ["points"], out)
end

# Move x (or another position) to its place when groups are side by side. The groups share the
# width that a single one would have. Returns the data and the width of each group
function dodged(plot_data, at, args_dict, ticks, width)
    out = discrete_to_position!(copy(plot_data), at, ticks)
    if string(get(args_dict, :position, "")) == "dodge"
        groups = position_groups(out)
        n = maximum(length(unique(groups[out[!, at] .== v])) for v in unique(out[!, at]))
        options = Dict{Any,Any}("position" => "dodge", "dodge_width" => get(args_dict, :dodge_width, width))
        for k in (:dodge_preserve, :position_reverse)
            haskey(args_dict, k) && (options[string(k)] = args_dict[k])
        end
        out = apply_position!(out, options, :Rangebars, ticks)
        args_dict[:position] = "identity"
        width /= n
    end
    return out, width
end

function compute_crossbar_box(aes_dict, args_dict, required_aes, plot_data)
    ticks = get!(args_dict, :axis_options, Dict{Symbol,Any}())
    w = pop!(args_dict, :width, 0.9 * args_dict[:data_resolution][:x])
    out, w = dodged(plot_data, :x, args_dict, ticks, w)
    out.points = _rectangles(out.x, (out.ymin .+ out.ymax) ./ 2, w, out.ymax .- out.ymin)
    return (aes_dict, args_dict, ["points"], select!(out, Not(intersect([:x, :y, :ymin, :ymax], propertynames(out)))))
end

function compute_crossbar_middle(aes_dict, args_dict, required_aes, plot_data)
    ticks = get!(args_dict, :axis_options, Dict{Symbol,Any}())
    w = pop!(args_dict, :width, 0.9 * args_dict[:data_resolution][:x])
    middle, w = dodged(plot_data, :x, args_dict, ticks, w)
    out = repeat(middle, inner=2)
    out.x = vcat(([x - w / 2, x + w / 2] for x in middle.x)...)
    return (aes_dict, args_dict, ["x", "y"], select!(out, Not(intersect([:ymin, :ymax], propertynames(out)))))
end

@testitem "bins" setup = [TidierPlotsSetup] begin
    using TidierPlots: bin_edges, bin_index
    @test bin_edges((0, 15)) ≈ 0:15
    @test bin_edges((0, 10); bins=5) ≈ 0:2:10
    @test bin_edges((1, 4); binwidth=1, center=0) ≈ 0.5:4.5
    @test bin_edges((1, 4); binwidth=1, boundary=0) ≈ 1:4
    @test bin_edges((2, 2)) == [1.5, 2.5]
    @test bin_edges((0, 9); bins=[0, 5, 10]) == [0, 5, 10]
    @test_throws ArgumentError bin_edges((0, 1); binwidth=0)
    @test bin_index([0, 1, 2, 3], [0, 1, 2]) == [1, 2, 2, 0]
    @test bin_index([0, 1, 2, 3], [0, 1, 2], "right") == [1, 1, 2, 0]

    args = Dict{Symbol,Any}(:data_range => Dict(:x => (0.0, 4.0)), :bins => 2)
    df = DataFrame(x=[0.0, 1, 3, 4], color=["b", "b", "a", "b"], group=["b", "b", "a", "b"])
    _, _, _, out = TidierPlots.compute_bin(Dict(), copy(args), ["x"], df)
    @test out.y == [0, 1, 2, 1] # "a" and then "b", in the same bins
    @test out.stack == [1, 1, 2, 2]
    args[:normalization] = :pdf
    _, _, _, out = TidierPlots.compute_bin(Dict(), args, ["x"], df)
    @test sum(out.y[1:2]) * 2 ≈ 1
end
