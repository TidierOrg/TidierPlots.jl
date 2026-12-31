struct PositionSpec
    name::String
    params::Dict{String,Any}
end

"""
    position_dodge(; width = nothing, preserve = "single", reverse = false)
    position_dodge2(; width = nothing, preserve = "single", padding = 0.1, reverse = false)

Place overlapping groups side by side. `position_dodge2` leaves a gap between bars and boxes.

Pass the result, or just `"dodge"`, to the `position` argument of a geom.

# Arguments

- `width`: the total width shared by the groups at one position, in data units (default: 90% of the distance
  between positions, or the width of the bars)
- `preserve`: with "single", all bars have the same width. With "total", the groups at a position share all of
  the space, so a bar without neighbors is wider
- `reverse`: whether the last group is on the left
- `padding`: the part of the width of a bar that is used as a gap

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species, y = bill_length_mm, color = sex)) +
    geom_point(position = position_dodge(width = 0.5))
ggplot(penguins, @aes(x = species, fill = island)) +
    geom_bar(position = position_dodge2(preserve = "total"))
```
"""
position_dodge(; width=nothing, preserve="single", reverse=false) = PositionSpec("dodge", _drop_nothing(
    "dodge_width" => width, "dodge_preserve" => check_preserve(preserve), "position_reverse" => reverse))
position_dodge2(; width=nothing, preserve="single", padding=0.1, reverse=false) = PositionSpec("dodge", _drop_nothing(
    "dodge_width" => width, "dodge_preserve" => check_preserve(preserve), "dodge_padding" => padding, "position_reverse" => reverse))

check_preserve(p) = string(p) in ("single", "total") ? string(p) :
                    throw(ArgumentError("preserve should be \"single\" or \"total\", not \"$p\""))

"""
    position_jitterdodge(; jitter_width = nothing, jitter_height = 0, dodge_width = 0.75, reverse = false, seed = nothing)

Place groups side by side, and move their points by a random amount. This matches points to dodged box plots.
`jitter_width` is the largest distance that points move. The default is 40% of the space of a group.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species, y = bill_length_mm, fill = sex)) +
    geom_boxplot(outliers = false) + geom_point(position = position_jitterdodge())
```
"""
position_jitterdodge(; jitter_width=nothing, jitter_height=0, dodge_width=0.75, reverse=false, seed=nothing) =
    PositionSpec("jitterdodge", _drop_nothing("position_jitter_width" => jitter_width,
        "position_jitter_height" => jitter_height, "dodge_width" => dodge_width, "position_reverse" => reverse, "seed" => seed))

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
    position_stack(; vjust = 1, reverse = false)
    position_fill(; vjust = 1, reverse = false)

Stack overlapping groups on top of each other. The first group is at the top, as in ggplot2. `position_fill` also scales
every stack to a height of 1.

- `vjust`: where points, lines and text are in their part of the stack, from 0 (the bottom) to 1 (the top)
- `reverse`: whether the first group is at the bottom

# Examples

```julia
df = DataFrame(x = ["a", "a", "b", "b"], n = [3, 5, 2, 4], g = ["u", "v", "u", "v"]);
ggplot(df, @aes(x = x, y = n, fill = g)) + geom_col() +
    geom_text(@aes(label = n), position = position_stack(vjust = 0.5), color = "white")
```
"""
position_stack(; vjust=1, reverse=false) =
    PositionSpec("stack", Dict{String,Any}("stack_vjust" => vjust, "position_reverse" => reverse))
position_fill(; vjust=1, reverse=false) =
    PositionSpec("fill", Dict{String,Any}("stack_vjust" => vjust, "position_reverse" => reverse))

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

const _position_names = ("identity", "none", "dodge", "dodge2", "jitter", "jitterdodge", "nudge", "stack", "fill", "quasirandom", "beeswarm")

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
    p = get(args_dict, "position", nothing)
    if p == "dodge2"
        args_dict["position"] = "dodge"
        get!(args_dict, "dodge_padding", 0.1)
    elseif !(p isa Union{Nothing,Tuple,Function}) && !(p in _position_names)
        throw(ArgumentError("There is no position \"$p\". Use one of $(join(repr.(_position_names), ", "))"))
    end
    return args_dict
end

const _x_positions = [:x, :xmin, :xmax]
const _y_positions = [:y, :ymin, :ymax, :lower, :upper]

# smallest distance between two different values, or 1 if there is only one
function value_spacing(v)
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

# the place of each row among the groups at the same position, and the number of these groups
function dodge_places(df, at, groups, args_dict)
    facets = hasproperty(df, :facet) ? df.facet : fill(1, nrow(df))
    order = Dict(g => i for (i, g) in enumerate(sort(unique(groups))))
    here = Dict{Any,Vector{Int}}()
    for key in zip(facets, at, groups)
        push!(get!(here, key[1:2], Int[]), order[key[3]])
    end
    foreach(v -> unique!(sort!(v)), values(here))
    n = [length(here[key]) for key in zip(facets, at)]
    k = [findfirst(==(order[g]), here[key]) for (key, g) in zip(zip(facets, at), groups)]
    if get(args_dict, "dodge_preserve", "single") == "single"
        for f in unique(facets)
            rows = findall(isequal(f), facets)
            n[rows] .= maximum(n[rows])
        end
    end
    get(args_dict, "position_reverse", false) && (k = n .+ 1 .- k)
    return k, n
end

function jitter!(df, args_dict, ticks)
    rng = haskey(args_dict, "seed") ? Random.MersenneTwister(args_dict["seed"]) : Random.default_rng()
    for (col, key) in ((:x, "position_jitter_width"), (:y, "position_jitter_height"))
        hasproperty(df, col) || continue
        discrete_to_position!(df, col, ticks)
        amount = get(args_dict, key, 0.4 * value_spacing(df[!, col]))
        df[!, col] = df[!, col] .+ (2 .* rand(rng, nrow(df)) .- 1) .* amount
    end
    return df
end

# points, lines and text get the place that they have in stacked bars
function stack_rows!(df, args_dict, fill_up)
    facets = hasproperty(df, :facet) ? df.facet : fill(1, nrow(df))
    codes = group_codes(df)
    get(args_dict, "position_reverse", false) && (codes = -codes)
    y, vjust = Float64.(df.y), get(args_dict, "stack_vjust", 1)
    tops, totals = Dict{Any,Float64}(), Dict{Any,Float64}()
    where(i) = (facets[i], df.x[i], y[i] < 0)
    out = similar(y)
    # the last group is at the bottom
    for i in sortperm(collect(zip(-codes, -(1:nrow(df)))))
        lo = get(tops, where(i), 0.0)
        out[i] = lo + vjust * y[i]
        tops[where(i)] = lo + y[i]
    end
    if fill_up
        for i in eachindex(y)
            key = where(i)[1:2]
            total = abs(get(tops, (key..., false), 0.0)) + abs(get(tops, (key..., true), 0.0))
            total == 0 || (out[i] /= total)
        end
    end
    df.y = out
    return df
end

# Makie can place bars itself, unless there are options that it does not have
function place_bars!(df, args_dict, ticks)
    along = string(get(args_dict, "direction", "y")) == "x"
    at, top = along ? (:y, :x) : (:x, :y)
    position = get(args_dict, "position", "identity")
    if position == "fill" && hasproperty(df, top)
        keys = hasproperty(df, :facet) ? [at, :facet] : [at]
        df = transform(groupby(df, keys), top => (y -> sum(y) == 0 ? float.(y) : y ./ sum(y)) => top)
    end
    moved = hasproperty(df, :dodge) && any(k -> haskey(args_dict, k), ("dodge_width", "dodge_preserve", "position_reverse", "dodge_padding"))
    just = get(args_dict, "just", 0.5)
    if just != 0.5
        # to the left or right of the place on the axis
        discrete_to_position!(df, at, ticks)
        w = hasproperty(df, :width) ? df.width : get(args_dict, "width", value_spacing(df[!, at]))
        w = w .* (1 - get(args_dict, "gap", 0.2))
        haskey(args_dict, "width") || hasproperty(df, :width) || (args_dict["width"] = value_spacing(df[!, at]))
        df[!, at] = df[!, at] .+ w .* (0.5 - just)
        moved || (df.__width = w isa AbstractVector ? w : fill(w, nrow(df)))
    end
    moved || return df

    discrete_to_position!(df, at, ticks)
    width = hasproperty(df, :width) ? df.width : get(args_dict, "width", value_spacing(df[!, at]))
    width = width .* (1 - get(args_dict, "gap", 0.2))
    dodge = df.dodge isa AbstractVector{<:Number} || df.dodge isa CategoricalArray ? df.dodge : CategoricalArray(df.dodge)
    k, n = dodge_places(df, df[!, at], dodge isa CategoricalArray ? levelcode.(dodge) : dodge, args_dict)
    df[!, at] = df[!, at] .+ get(args_dict, "dodge_width", width) .* ((k .- 0.5) ./ n .- 0.5)
    df.__width = width ./ n .* (1 - get(args_dict, "dodge_padding", 0))
    return select!(df, Not(:dodge))
end

function apply_position!(df::DataFrame, args_dict::Dict, visual::Symbol, ticks::Dict)
    position = get(args_dict, "position", "identity")
    has_facet = hasproperty(df, :facet)

    if position isa Function
        # it gets numbers, also for categories
        foreach(col -> discrete_to_position!(df, col, ticks), intersect(propertynames(df), [_x_positions; _y_positions]))
        visual == :BarPlot && (df = place_bars!(df, merge(args_dict, Dict("position" => "identity")), ticks))
        df = position(df)
        df isa AbstractDataFrame || throw(ArgumentError("A position should return a DataFrame, not a $(typeof(df))"))
    elseif visual == :Ribbon && hasproperty(df, :y) && !hasproperty(df, :lower)
        df = place_area!(df, args_dict)
    elseif visual == :BarPlot
        df = place_bars!(df, args_dict, ticks)
    elseif position in ("stack", "fill") && !(visual in (:Ribbon, :Poly)) && hasproperty(df, :x) && hasproperty(df, :y)
        df = stack_rows!(df, args_dict, position == "fill")
    elseif position in ("dodge", "jitterdodge") && !(visual in (:BoxPlot, :Violin, :RainClouds)) && hasproperty(df, :x)
        discrete_to_position!(df, :x, ticks)
        width = get(args_dict, "dodge_width", nothing)
        width = isnothing(width) ? 0.9 * value_spacing(df.x) : width
        k, n = dodge_places(df, df.x, position_groups(df), args_dict)
        shift = width .* ((k .- 0.5) ./ n .- 0.5)
        for col in intersect(_x_positions, propertynames(df))
            df[!, col] = df[!, col] .+ shift
        end
        if position == "jitterdodge"
            get!(args_dict, "position_jitter_width", 0.4 * width / maximum(n))
            jitter!(df, args_dict, ticks)
        end
    elseif position == "jitter"
        jitter!(df, args_dict, ticks)
    elseif position in ("quasirandom", "beeswarm")
        at, along = _is_discrete(df.y) && !_is_discrete(df.x) ? (:y, :x) : (:x, :y)
        discrete_to_position!(df, along, ticks)
        discrete_to_position!(df, at, ticks)
        amount = get(args_dict, "quasirandom_width", 0.4 * value_spacing(df[!, at]))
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

    @test TidierPlots.value_spacing([3, 1, 1.5]) == 0.5
    @test plot_will_render(ggplot(penguins, @aes(x = species, y = bill_length_mm, color = sex)) +
                           geom_point(position="dodge"))
end

# issue 240
@testitem "position_dodge2 and position_jitterdodge" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    bars(p) = first(find_axis(TidierPlots.as_GridLayout(p)).plots)
    df = DataFrame(x=["a", "a", "b"], g=["u", "v", "v"], n=[1, 2, 3])
    p = ggplot(df, @aes(x, n, fill = g))

    # by default, all bars have the same width
    single = bars(p + geom_col(position=position_dodge()))
    @test single.args[1] ≈ [0.8, 1.2, 1.8]
    @test all(≈(0.4), single.kwargs[:width])
    total = bars(p + geom_col(position=position_dodge(preserve="total")))
    @test total.args[1] ≈ [0.8, 1.2, 2]
    @test total.kwargs[:width] ≈ [0.4, 0.4, 0.8]
    @test bars(p + geom_col(position=position_dodge(reverse=true))).args[1][1:2] ≈ [1.2, 0.8]
    @test all(≈(0.36), bars(p + geom_col(position="dodge2")).kwargs[:width])
    @test bars(p + geom_col(width=0.5, position=position_dodge(width=1))).args[1][1:2] ≈ [0.75, 1.25]

    # points that match dodged boxes
    points = bars(p + geom_point(position=position_jitterdodge(seed=1)))
    @test all(points.args[1][1:2] .!= [1 - 0.75 / 4, 1 + 0.75 / 4])
    @test all(abs.(points.args[1][1:2] .- [1 - 0.75 / 4, 1 + 0.75 / 4]) .<= 0.15)
    @test points.args[2] == [1, 2, 3]

    @test_throws ArgumentError draw_ggplot(p + geom_col(position="bananas"))
    @test_throws ArgumentError position_dodge(preserve="nope")
    for q in (position_dodge2(preserve="total"), position_dodge2(padding=0.3), "dodge2")
        @test plot_will_render(p + geom_col(position=q))
        @test plot_will_render(ggplot(penguins, @aes(species, fill = sex)) + geom_bar(position=q))
        @test plot_will_render(ggplot(penguins, @aes(species, body_mass_g, fill = sex)) + geom_boxplot(position=q))
        @test plot_will_render(ggplot(penguins, @aes(body_mass_g, fill = sex)) + geom_histogram(position=q))
    end
end

# issue 228
@testitem "stacks and bars" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    drawn(p) = axis(p).plots
    df = DataFrame(x=["a", "a", "b", "b"], n=[3, 5, 2, 4], g=["u", "v", "u", "v"])
    p = ggplot(df, @aes(x, n, fill = g))

    # the first group is at the top
    ys(position) = reduce(vcat, [s.args[2] for s in drawn(p + geom_text(aes(label=:n), position=position))])
    @test ys("stack") == [8, 5, 6, 4]
    @test ys(position_stack(vjust=0.5)) == [6.5, 2.5, 5, 2]
    @test ys(position_stack(reverse=true)) == [3, 8, 2, 6]
    @test ys(position_fill(vjust=0)) ≈ [5 / 8, 0, 4 / 6, 0]
    @test only(drawn(p + geom_col())).kwargs[:stack] == [2, 1, 2, 1]
    @test only(drawn(p + geom_col(position=position_stack(reverse=true)))).kwargs[:stack] == [1, 2, 1, 2]
    lines = drawn(ggplot(df, @aes(x, n, color = g)) + geom_line(position="stack"))
    @test sort([l.args[2] for l in lines]) == [[5, 4], [8, 6]]
    areas = DataFrame(x=[1, 2, 1, 2], y=1:4, g=["u", "u", "v", "v"])
    upper(a) = [b.args[3] for b in drawn(ggplot(areas, @aes(x, y, fill = g)) + a)]
    @test upper(geom_area()) == [[4, 6], [3, 4]] || upper(geom_area()) == [[3, 4], [4, 6]]
    @test sort(upper(geom_area(position=position_stack(reverse=true)))) == [[1, 2], [4, 6]]

    # just
    @test first(drawn(p + geom_col(just=0))).args[1] ≈ [1.4, 1.4, 2.4, 2.4]
    @test first(drawn(p + geom_col(just=1, width=0.5))).args[1] ≈ [0.75, 0.75, 1.75, 1.75]
    @test axis(p + geom_col(just=0)).kwargs[:xticks] == (1:2, ["a", "b"])
    @test plot_will_render(p + geom_col(just=0, position="dodge"))

    # histograms along y, with breaks
    h = ggplot(penguins, @aes(y = body_mass_g)) + geom_histogram(breaks=[2500, 4000, 6500])
    @test only(drawn(h)).kwargs[:direction] == :x
    @test only(drawn(h)).args[1] ≈ [3250, 5250]
    @test sum(only(drawn(h)).args[2]) == nrow(penguins)
    @test axis(h).kwargs[:xlabel] == "count"
    @test plot_images_equal(ggplot(penguins, @aes(body_mass_g)) + geom_freqpoly() + coord_flip(),
        ggplot(penguins, @aes(y = body_mass_g)) + geom_freqpoly())

    # bins are equally wide on the scale
    logs = DataFrame(x=[1.0, 10, 100, 1000, 10000])
    bars = only(drawn(ggplot(logs, @aes(x)) + geom_histogram(bins=4) + scale_x_log10()))
    @test bars.args[2] == [1, 1, 1, 2]
    @test bars.kwargs[:width] ≈ [9, 90, 900, 9000]
    @test bars.args[1] ≈ [5.5, 55, 550, 5500]
    logs.x[1] = 0
    @test_logs (:warn, r"Removed 1 row") match_mode=:any drawn(ggplot(logs, @aes(x)) + geom_histogram() + scale_x_log10())
    @test plot_will_render(ggplot(penguins, @aes(body_mass_g, color = species)) + geom_freqpoly() + scale_x_log10())
end
