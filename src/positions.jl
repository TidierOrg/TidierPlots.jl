struct PositionSpec
    name::String
    params::Dict{String,Any}
end

"""
    position_dodge(; width = nothing)

Place overlapping groups side by side. `width` is the total width shared by the groups at
one position, in data units (default: 90% of the distance between positions).

Pass the result, or just `"dodge"`, to the `position` argument of a geom.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species, y = bill_length_mm, color = sex)) +
    geom_point(position = position_dodge(width = 0.5))
```
"""
position_dodge(; width=nothing) = PositionSpec("dodge", _drop_nothing("dodge_width" => width))

"""
    position_jitter(; width = nothing, height = nothing, seed = nothing)

Move points by a random amount to reduce overlap. `width` and `height` are the largest
distance moved in each direction, in data units (default: 40% of the distance between
positions). Set `seed` to get the same plot every time.
"""
position_jitter(; width=nothing, height=nothing, seed=nothing) =
    PositionSpec("jitter", _drop_nothing(
        "position_jitter_width" => width,
        "position_jitter_height" => height,
        "seed" => seed))

"""
    position_nudge(; x = 0, y = 0)

Move everything in a layer by a fixed distance, in data units.
"""
position_nudge(; x=0, y=0) = PositionSpec("nudge", Dict{String,Any}("nudge_x" => x, "nudge_y" => y))

"""
    position_stack()

Stack overlapping groups on top of each other. The first group is at the top, as in ggplot2.
"""
position_stack() = PositionSpec("stack", Dict{String,Any}())

"""
    position_fill()

Stack overlapping groups and scale every stack to a height of 1.
"""
position_fill() = PositionSpec("fill", Dict{String,Any}())

"""
    position_identity()

Do not move anything.
"""
position_identity() = PositionSpec("identity", Dict{String,Any}())

"""
    position_quasirandom(; width = nothing, dodge_width = nothing)

Spread points within each category, following their density. See [`geom_quasirandom`](@ref).
"""
position_quasirandom(; width=nothing, dodge_width=nothing) =
    PositionSpec("quasirandom", _drop_nothing("quasirandom_width" => width, "dodge_width" => dodge_width))

_drop_nothing(ps::Pair...) = Dict{String,Any}(k => v for (k, v) in ps if !isnothing(v))

# a position object becomes its name plus ordinary arguments, so geoms only see strings
function resolve_position!(args_dict::Dict)
    p = get(args_dict, "position", nothing)
    if p isa PositionSpec
        args_dict["position"] = p.name
        for (k, v) in p.params
            args_dict[k] = v
        end
    elseif p isa Symbol
        args_dict["position"] = string(p)
    end
    return args_dict
end

const _x_positions = [:x, :xmin, :xmax]
const _y_positions = [:y, :ymin, :ymax, :lower, :upper]

# smallest distance between two different values, or 1 if there is only one
function resolution(v)
    u = sort(unique(skipmissing(v)))
    length(u) < 2 && return 1.0
    return Float64(minimum(diff(u)))
end

_is_discrete(v) = nonmissingtype(eltype(v)) <: Union{AbstractString,AbstractChar,CategoricalValue,Bool}

# replace a text column with the position of its levels, and remember the levels for the axis
function discrete_to_position!(df::DataFrame, col::Symbol, ticks::Dict)
    (hasproperty(df, col) && _is_discrete(df[!, col])) || return df
    cats = df[!, col] isa CategoricalArray ? df[!, col] : CategoricalArray(df[!, col])
    df[!, col] = Float64.(levelcode.(cats))
    ticks[Symbol(string(first(string(col))) * "ticks")] = (collect(1:length(levels(cats))), string.(levels(cats)))
    return df
end

# groups that are formed by every discrete aesthetic, for positions
function position_groups(df::DataFrame)
    hasproperty(df, :group) && length(unique(df.group)) > 1 && return df.group
    cols = [c for c in propertynames(df)
            if !(c in vcat(_x_positions, _y_positions, [:group, :facet, :text, :points])) && _is_discrete(df[!, c])]
    isempty(cols) && return fill(1, nrow(df))
    return [join(string.(Tuple(row)), "\x1f") for row in eachrow(df[!, cols])]
end

# numbers between 0 and 1 that are evenly spread for every n
van_der_corput(n::Integer) = sum(d / 2.0^i for (i, d) in enumerate(digits(n; base=2)))

"""
Internal function. How far to move points with the values `v`, from -1 to 1.
"""
function quasirandom_offsets(v)
    n = length(v)
    n == 1 && return [0.0]
    lo, hi = extrema(v)
    density = lo == hi ? ones(n) : max.(KernelDensity.pdf(KernelDensity.kde(Float64.(v)), Float64.(v)), 0)
    rank = invperm(sortperm(v))
    return (2 .* van_der_corput.(rank) .- 1) .* density ./ maximum(density)
end

function apply_position!(df::DataFrame, args_dict::Dict, visual::Symbol, ticks::Dict)
    position = get(args_dict, "position", "identity")
    has_facet = hasproperty(df, :facet)

    if position == "dodge" && !(visual in (:BarPlot, :BoxPlot, :Violin, :RainClouds)) && hasproperty(df, :x)
        discrete_to_position!(df, :x, ticks)
        width = get(args_dict, "dodge_width", nothing)
        width = isnothing(width) ? 0.9 * resolution(df.x) : width
        g = position_groups(df)
        shift = zeros(nrow(df))
        for facet in (has_facet ? unique(df.facet) : [nothing])
            rows = has_facet ? findall(isequal(facet), df.facet) : collect(1:nrow(df))
            at = Dict{Any,Vector{Any}}()
            for i in rows
                push!(get!(at, df.x[i], []), g[i])
            end
            groups = Dict(k => sort(unique(v)) for (k, v) in at)
            n = maximum(length, values(groups); init=1)
            for i in rows
                k = findfirst(isequal(g[i]), groups[df.x[i]])
                shift[i] = width * ((k - 0.5) / n - 0.5)
            end
        end
        for col in intersect(_x_positions, propertynames(df))
            df[!, col] = df[!, col] .+ shift
        end
    elseif position == "jitter"
        rng = haskey(args_dict, "seed") ? Random.MersenneTwister(args_dict["seed"]) : Random.default_rng()
        for (col, key) in ((:x, "position_jitter_width"), (:y, "position_jitter_height"))
            hasproperty(df, col) || continue
            discrete_to_position!(df, col, ticks)
            amount = get(args_dict, key, 0.4 * resolution(df[!, col]))
            df[!, col] = df[!, col] .+ (2 .* rand(rng, nrow(df)) .- 1) .* amount
        end
    elseif position in ("quasirandom", "beeswarm")
        at, along = _is_discrete(df.y) && !_is_discrete(df.x) ? (:y, :x) : (:x, :y)
        discrete_to_position!(df, along, ticks)
        discrete_to_position!(df, at, ticks)
        amount = get(args_dict, "quasirandom_width", 0.4 * resolution(df[!, at]))
        groups = fill(1, nrow(df))
        if haskey(args_dict, "dodge_width") && at == :x
            groups = position_groups(df)
            df = apply_position!(df, merge(args_dict, Dict("position" => "dodge")), visual, ticks)
        end
        cells = DataFrame(at=df[!, at], group=groups, facet=has_facet ? df.facet : fill(1, nrow(df)))
        moved = Float64.(df[!, at])
        # the size of a point of 9 pixels, if the panel is about 500 pixels wide and high
        spacing = get(args_dict, "beeswarm_spacing", 1)
        extent(v) = (r = maximum(v) - minimum(v); r > 0 ? r : 1.0)
        diameter = 0.02 * spacing .* (extent(moved), extent(df[!, along]))
        for rows in groupby(cells, [:at, :group, :facet])
            i = parentindices(rows)[1]
            if position == "quasirandom"
                moved[i] .+= amount .* quasirandom_offsets(df[i, along])
            elseif diameter[1] > 0
                moved[i] .+= diameter[1] .* beeswarm_offsets(df[i, along] ./ diameter[2])
            end
        end
        df[!, at] = moved
    elseif position == "fill" && visual == :BarPlot && hasproperty(df, :y)
        keys = has_facet ? [:x, :facet] : [:x]
        df = transform(groupby(df, keys), :y => (y -> sum(y) == 0 ? float.(y) : y ./ sum(y)) => :y)
    end

    for (cols, key) in ((_x_positions, "nudge_x"), (_y_positions, "nudge_y"))
        by = get(args_dict, key, 0)
        by == 0 && continue
        for col in intersect(cols, propertynames(df))
            discrete_to_position!(df, col, ticks)
            df[!, col] = df[!, col] .+ by
        end
    end
    return df
end

@testitem "positions" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=["a", "a", "b", "b"], y=[1.0, 3.0, 2.0, 2.0], color=["u", "v", "u", "v"], group=[1, 1, 1, 1])
    ticks = Dict{Symbol,Any}()
    d = TidierPlots.apply_position!(copy(df), Dict{Any,Any}("position" => "dodge", "dodge_width" => 1.0), :Scatter, ticks)
    @test d.x ≈ [0.75, 1.25, 1.75, 2.25]
    @test ticks[:xticks] == ([1, 2], ["a", "b"])

    d = TidierPlots.apply_position!(copy(df), Dict{Any,Any}("position" => "fill"), :BarPlot, ticks)
    @test d.y ≈ [0.25, 0.75, 0.5, 0.5]

    args = TidierPlots.resolve_position!(Dict{Any,Any}("position" => position_nudge(y=0.5)))
    @test args["position"] == "nudge"
    @test TidierPlots.apply_position!(copy(df), args, :Text, ticks).y == df.y .+ 0.5

    j = Dict{Any,Any}("position" => position_jitter(width=0.1, height=0, seed=1))
    TidierPlots.resolve_position!(j)
    a = TidierPlots.apply_position!(copy(df), j, :Scatter, ticks)
    b = TidierPlots.apply_position!(copy(df), j, :Scatter, ticks)
    @test a.x == b.x
    @test a.y == df.y
    @test all(abs.(a.x .- [1, 1, 2, 2]) .<= 0.1)

    @test TidierPlots.resolution([3, 1, 1.5]) == 0.5
    @test plot_will_render(ggplot(penguins, @aes(x = species, y = bill_length_mm, color = sex)) +
                           geom_point(position="dodge"))
end
