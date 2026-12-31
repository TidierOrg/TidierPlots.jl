# axes with categories

const _discrete_axis_options = [:name, :breaks, :labels, :limits, :drop, :na_translate, :expand, :position, :guide]

function discrete_scale_to_ggoptions(args_dict::Dict)
    own = Dict{Symbol,Any}(Symbol(k) => pop!(args_dict, k) for k in ("breaks", "labels", "limits", "drop", "na_translate")
                           if haskey(args_dict, k))
    scale = continuous_scale_to_ggoptions(args_dict)
    scale.opt[Symbol(args_dict["scale"], "_discrete")] = own
    return scale
end

"""
    scale_x_discrete(; name, limits, breaks, labels, drop = true, na_translate = true, expand, position, guide)
    scale_y_discrete(; ...)

An axis with categories.

# Arguments

- `name`: the title of the axis
- `limits`: the categories that are shown, in this order, or a function of all categories such as `reverse`
- `breaks`: the categories that have a tick
- `labels`: how categories are written: a vector with a label for each of the `breaks` (or all categories), a
  `Dict`, or a function
- `drop`: whether levels of a `CategoricalArray` that are not in the data are left out
- `na_translate`: whether missing values are a category
- `expand`, `position`, `guide`: see [`scale_x_continuous`](@ref)

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = species, y = body_mass_g)) + geom_boxplot()
p + scale_x_discrete("Kind", labels = Dict("Adelie" => "A"))
p + scale_x_discrete(limits = ["Gentoo", "Adelie"])
```
"""
scale_x_discrete = scale_template("x", discrete_scale_to_ggoptions; known=_discrete_axis_options)
scale_y_discrete = scale_template("y", discrete_scale_to_ggoptions; known=_discrete_axis_options)

# the columns of a layer that are positions on an axis
function position_mappings(plot::GGPlot, geom::Geom, axis)
    data = isnothing(geom.data) ? plot.data : geom.data
    aes = get(geom.args, "inherit_aes", true) ? merge(plot.default_aes, geom.aes) : geom.aes
    isnothing(data) && return data, Pair[]
    names = axis == :x ? _x_positions : _y_positions
    return data, Pair[aes[k] for k in names if haskey(aes, k) && !is_after_stat(aes[k]) &&
                                               all(c -> hasproperty(data, c), source_columns(aes[k]))]
end

function used_levels(v, drop)
    cats = as_categories(v)
    drop || return scale_key.(levels(cats))
    used = Set(skipmissing(levelcode.(cats)))
    return [scale_key(l) for (i, l) in enumerate(levels(cats)) if i in used]
end

"""
Internal function. The categories on an axis, which are the same for all layers, or `nothing` if there are none.
"""
function axis_categories(plot::GGPlot, axis, options::Dict)
    domain, has_missing, found = String[], false, false
    for geom in plot.geoms
        data, mappings = position_mappings(plot, geom, axis)
        for m in mappings
            v = evaluate_aes(m, data)
            _is_discrete(v) || continue
            found = true
            has_missing |= any(ismissing, v)
            append!(domain, used_levels(v, get(options, :drop, true)))
        end
    end
    found || return nothing
    append!(domain, scale_key.(get(options, :include, [])))
    # the order is the one of the first layer, and other layers add to it
    domain = unique(domain)
    limits = get(options, :limits, nothing)
    isnothing(limits) || (domain = scale_key.(collect(limits isa Function ? limits(domain) : limits)))
    has_missing && get(options, :na_translate, true) && isnothing(limits) && push!(domain, "NA")
    return domain
end

"""
Internal function. Gives every layer the categories of the axis. Only changes layers that have other ones.
"""
function discrete_positions!(aes_dict, plot_data, categories)
    for (axis, domain) in categories, k in own_aes(aes_dict, plot_data, axis == :x ? _x_positions : _y_positions)
        v = evaluate_aes(aes_dict[k], plot_data)
        _is_discrete(v) || continue
        !any(ismissing, v) && used_levels(v, false) == domain && continue
        keys_ = scale_key.(v)
        keep = in.(keys_, Ref(Set(domain)))
        plot_data = plot_data[keep, :]
        name = Symbol("__scaled_", k)
        plot_data[!, name] = CategoricalArray(keys_[keep]; levels=domain)
        aes_dict[k] = name => identity
    end
    return plot_data
end

# whether two aesthetics divide the data into the same categories
function same_variable(data::DataFrame, a::Pair, b::Pair)
    first(a) == first(b) && return true
    u, v = evaluate_aes(a, data), evaluate_aes(b, data)
    (_is_discrete(u) && _is_discrete(v)) || return false
    return scale_key.(u) == scale_key.(v)
end

"""
Internal function. The ticks of an axis with categories.
"""
function discrete_ticks!(axis_options, axis, domain, options::Dict)
    ticks, format = Symbol(axis, :ticks), Symbol(axis, :tickformat)
    get(axis_options, ticks, nothing) isa Tuple || return axis_options
    options = copy(options)
    haskey(axis_options, format) && !haskey(options, :labels) && (options[:labels] = axis_options[format])
    delete!(axis_options, format)
    if haskey(options, :breaks) && isnothing(options[:breaks])
        axis_options[ticks] = (Int[], String[])
        return axis_options
    end
    breaks = collect(something(get(options, :breaks, nothing), domain))
    labels = guide_labels(options, breaks)
    at = [findfirst(==(scale_key(b)), domain) for b in breaks]
    shown = findall(!isnothing, at)
    axis_options[ticks] = (Int[at[i] for i in shown], labels[shown])
    return axis_options
end

# issue 245
@testitem "discrete axes" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    ticks(p, k=:xticks) = axis(p).kwargs[k]
    df = DataFrame(g=["b", "a", "c", "b"], y=1:4)
    p = ggplot(df, @aes(x = g, y = y)) + geom_point()
    xs(p) = axis(p).plots[1].args[1]

    @test ticks(p) == (1:3, ["a", "b", "c"])
    @test axis(p + scale_x_discrete("Group")).kwargs[:xlabel] == "Group"

    # limits choose and order the categories
    limited = p + scale_x_discrete(limits=["c", "b"])
    @test ticks(limited) == (1:2, ["c", "b"])
    @test xs(limited) == [2, 1, 2]
    @test ticks(p + scale_x_discrete(limits=reverse))[2] == ["c", "b", "a"]
    bars = ggplot(df, @aes(x = g)) + geom_bar() + scale_x_discrete(limits=["c", "b", "z"])
    @test ticks(bars)[2] == ["c", "b", "z"]
    @test axis(bars).plots[1].args == [[1, 2], [1, 2]]

    # labels
    @test ticks(p + scale_x_discrete(labels=["A", "B", "C"]))[2] == ["A", "B", "C"]
    @test ticks(p + scale_x_discrete(labels=Dict("a" => "A")))[2] == ["A", "b", "c"]
    @test ticks(p + scale_x_discrete(labels=v -> uppercase.(v)))[2] == ["A", "B", "C"]
    @test ticks(p + scale_x_continuous(labels=v -> uppercase.(v)))[2] == ["A", "B", "C"]
    @test ticks(p + scale_x_discrete(breaks=["c", "a"], labels=["C", "A"])) == ([3, 1], ["C", "A"])
    @test ticks(p + scale_x_discrete(breaks=nothing)) == ([], [])
    @test ticks(p + coord_flip() + scale_x_discrete(labels=["A", "B", "C"]), :yticks)[2] == ["A", "B", "C"]

    # levels that are not used, and missing values
    cats = DataFrame(g=CategoricalArray(["b", "a"], levels=["c", "b", "a"]), y=1:2)
    q = ggplot(cats, @aes(x = g, y = y)) + geom_point()
    @test ticks(q)[2] == ["b", "a"]
    @test ticks(q + scale_x_discrete(drop=false))[2] == ["c", "b", "a"]
    gaps = DataFrame(g=["b", missing, "a"], y=1:3)
    r = ggplot(gaps, @aes(x = g, y = y)) + geom_point()
    @test ticks(r)[2] == ["a", "b", "NA"]
    @test xs(r) == [2, 3, 1]
    @test xs(r + scale_x_discrete(na_translate=false)) == [2, 1]

    # layers with other categories share the axis
    both = p + geom_point(DataFrame(g=["c", "d"], y=1:2), @aes(x = g, y = y))
    @test ticks(both)[2] == ["a", "b", "c", "d"]
    @test axis(both).plots[2].args[1] == [3, 4]

    # a box plot that is filled by the variable on the axis has one box in every place
    box = ggplot(penguins, @aes(x = species, y = body_mass_g, fill = species)) + geom_boxplot()
    @test !haskey(axis(box + scale_x_discrete(limits=["Gentoo", "Adelie"])).plots[1].kwargs, :dodge)
    @test plot_will_render(box + scale_x_discrete(limits=["Gentoo", "Adelie"]))
    @test_throws ArgumentError scale_x_discrete(trans=log10)
    @test ticks(ggplot(df, @aes(x = y, y = g)) + geom_point() + scale_y_discrete(limits=["c", "a"]), :yticks)[2] == ["c", "a"]
end
