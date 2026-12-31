"""
    cut_interval(x; n = nothing, length = nothing, labels, digits = 3)
    cut_number(x; n, labels, digits = 3)
    cut_width(x; width, center = nothing, boundary = nothing, closed = "right", labels, digits = 3)

Turn numbers into categories: `cut_interval` makes `n` groups with the same range (or groups with this `length`), `cut_number` makes `n` groups with about the same number of
values, and `cut_width` makes groups with a `width`. `n` and `width` can be given without a name.

Returns a `CategoricalArray` whose levels are in order. Missing values stay missing. In [`@aes`](@ref aes), these functions get the whole column.

# Arguments

- `center`, `boundary`: the middle of a group, or a place where two of them meet. Only one of them can be given. By default, zero is the center of a group
- `closed`: which end of a group is part of it, "right" or "left"
- `labels`: the names of the groups, instead of their ranges
- `digits`: the number of digits in the labels. There are more if this is needed to tell the ranges apart

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(body_mass_g, bill_length_mm, group = cut_width(body_mass_g, 500))) + geom_boxplot()
ggplot(penguins, @aes(cut_number(body_mass_g, 4), bill_length_mm)) + geom_boxplot()
```
"""
cut_interval(x, n_=nothing; n=n_, length=nothing, kwargs...) = _cut_interval(x, n, length; kwargs...)
function _cut_interval(x, n, length; kwargs...)
    isnothing(n) == isnothing(length) && throw(ArgumentError("cut_interval needs either n or length"))
    lo, hi = Float64.(extrema(finite_values(x)))
    if isnothing(length)
        edges = collect(range(lo, hi; length=whole_number(n) + 1))
    else
        length > 0 || throw(ArgumentError("length should be larger than zero"))
        first_, last_ = floor(Int, lo / length + 1e-9), ceil(Int, hi / length - 1e-9)
        edges = collect(first_:max(last_, first_ + 1)) .* Float64(length)
    end
    return cut_at(x, edges; kwargs...)
end

function cut_number(x, n_=nothing; n=n_, kwargs...)
    edges = quantile(finite_values(x), range(0, 1; length=whole_number(n) + 1))
    allunique(edges) || throw(ArgumentError("There are not enough different values to make $n groups."))
    return cut_at(x, Float64.(edges); kwargs...)
end

function cut_width(x, width_=nothing; width=width_, center=nothing, boundary=nothing, closed="right", kwargs...)
    isnothing(width) && throw(ArgumentError("cut_width needs a width"))
    width > 0 || throw(ArgumentError("width should be larger than zero"))
    isnothing(center) || isnothing(boundary) || throw(ArgumentError("Only one of center and boundary can be given"))
    string(closed) in ("left", "right") || throw(ArgumentError("closed should be \"left\" or \"right\", not \"$closed\""))
    lo, hi = Float64.(extrema(finite_values(x)))
    # as in ggplot2, zero is in the middle of a group
    boundary = isnothing(center) ? something(boundary, width / 2) : center - width / 2
    start = boundary + floor((lo - boundary) / width) * width
    edges = start .+ (0:max(1, ceil(Int, (hi - start) / width - 1e-9))) .* Float64(width)
    return cut_at(x, collect(edges); closed=string(closed), kwargs...)
end

@doc (@doc cut_interval) cut_number
@doc (@doc cut_interval) cut_width

function finite_values(x)
    values = [v for v in skipmissing(x) if isfinite(v)]
    isempty(values) && throw(ArgumentError("There are no values to make groups of."))
    return values
end

whole_number(n) = n isa Real && isinteger(n) && n >= 1 ? Int(n) : throw(ArgumentError("n should be a whole number that is at least 1, not $n"))

# categories between the edges. Both ends of the first or last one are part of it
function cut_at(x, edges; closed="right", labels=nothing, digits=3)
    n = length(edges) - 1
    if isnothing(labels)
        text = string.(edges)
        for d in digits:17
            text = _number_text.(edges, d)
            allunique(text) && break
        end
        labels = [closed == "right" ? string(i == 1 ? "[" : "(", text[i], ",", text[i+1], "]") :
                  string("[", text[i], ",", text[i+1], i == n ? "]" : ")") for i in 1:n]
    end
    length(labels) == n || throw(ArgumentError("There are $n groups, but $(length(labels)) labels."))
    labels = string.(labels)
    function group(v)
        ismissing(v) || !isfinite(v) ? missing :
        labels[clamp(closed == "right" ? searchsortedfirst(edges, v) - 1 : searchsortedlast(edges, v), 1, n)]
    end
    return CategoricalArray(Missing <: eltype(x) || any(v -> !isfinite(v), x) ? Union{Missing,String}[group(v) for v in x] : String[group(v) for v in x];
        levels=labels, ordered=true)
end

function _number_text(v, digits)
    v = round(v; sigdigits=digits)
    return isinteger(v) && abs(v) < 1e15 ? string(Int(v)) : string(v)
end

"""
    resolution(x; zero = true)

The smallest distance between two different values, which is what the width of bars and the distance of random points are relative to. The distance to zero counts as well if `zero` is `true`. It
is 1 for whole numbers, categories, and a single value.

# Examples

```julia
resolution([2, 4, 10])
resolution([0.5, 1.5, 1.75], zero = false)
```
"""
function resolution(x; zero=true)
    values = collect(skipmissing(x))
    (_is_discrete(x) || eltype(values) <: Integer || isempty(values) || allequal(values)) && return 1.0
    values = sort(unique(zero ? [values; 0] : values))
    gaps = Float64.(diff(values))
    # tiny differences are errors of rounding
    return minimum(filter(>(sqrt(eps()) * maximum(abs, values)), gaps); init=Float64(values[end] - values[1]))
end

# functions that need all rows of a column, which would otherwise get one row at a time in `@aes`
const _column_functions = (:cut_interval, :cut_number, :cut_width, :resolution)

function keep_whole(expr)
    expr isa Expr || return expr
    expr = Expr(expr.head, keep_whole.(expr.args)...)
    return expr.head == :call && expr.args[1] in _column_functions ? Expr(:call, :~, expr) : expr
end

# issue 262
@testitem "cutting numbers into groups" setup=[TidierPlotsSetup] begin
    x = [0, 1, 2, 5, 10]
    @test string.(cut_interval(x, 2)) == ["[0,5]", "[0,5]", "[0,5]", "[0,5]", "(5,10]"]
    @test levels(cut_interval(x; n=2)) == ["[0,5]", "(5,10]"]
    @test levels(cut_interval(x; length=4)) == ["[0,4]", "(4,8]", "(8,12]"]
    @test levels(cut_interval(x, 2; labels=["low", "high"])) == ["low", "high"]
    @test_throws ArgumentError cut_interval(x)
    @test_throws ArgumentError cut_interval(x, 2; length=3)
    @test_throws ArgumentError cut_interval(x, 2; labels=["low"])

    groups = cut_number(1:100, 4)
    @test [count(==(l), groups) for l in levels(groups)] == [25, 25, 25, 25]
    @test cut_number(1:100; n=4) == groups
    @test_throws "not enough" cut_number([1, 1, 1, 2], 4)

    # the same as in R: cut_width(c(0, 1, 2, 5, 10), 4)
    @test levels(cut_width(x, 4)) == ["[-2,2]", "(2,6]", "(6,10]"]
    @test levels(cut_width(x; width=5, boundary=0)) == ["[0,5]", "(5,10]"]
    @test levels(cut_width(x, 5; center=0)) == ["[-2.5,2.5]", "(2.5,7.5]", "(7.5,12.5]"]
    @test string.(cut_width(x, 5; boundary=0, closed="left")) == ["[0,5)", "[0,5)", "[0,5)", "[5,10]", "[5,10]"]
    @test_throws ArgumentError cut_width(x, 5; center=0, boundary=1)
    @test isequal(ismissing.(cut_width([1, missing, NaN], 1)), [false, true, true])
    @test levels(cut_interval([1000.1, 1000.2], 2)) == ["[1000.1,1000.15]", "(1000.15,1000.2]"]

    @test resolution([2.0, 4, 10]) == 2
    @test resolution([0.5, 1.5, 1.75]) == 0.25
    @test resolution([0.5, 1.5]) == 0.5
    @test resolution([0.5, 1.5]; zero=false) == 1
    @test resolution([2, 4]) == resolution(["a", "b"]) == resolution([2.5]) == 1

    # whole columns in @aes
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    p = ggplot(penguins, @aes(body_mass_g, bill_length_mm, group = cut_width(body_mass_g, 1000))) + geom_boxplot()
    @test length(find_axis(TidierPlots.as_GridLayout(p)).plots) == length(levels(cut_width(penguins.body_mass_g, 1000)))
    q = ggplot(penguins, @aes(cut_number(body_mass_g, 4), bill_length_mm)) + geom_boxplot()
    @test find_axis(TidierPlots.as_GridLayout(q)).kwargs[:xticks][2] == levels(cut_number(penguins.body_mass_g, 4))
    @test plot_will_render(q + facet_wrap(@vars(cut_width(bill_depth_mm, 5))))
end
