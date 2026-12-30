# marks the function of an aesthetic that is evaluated after the statistic of the geom
struct AfterStat <: Function
    f::Any
end

(a::AfterStat)(args...) = a.f(args...)

"""
    after_stat(column)
    after_stat(columns => function)

Use a value that is calculated by the geom, instead of a column of the data, in `aes` or `@aes`.

The values that can be used are:

- `geom_bar`: `count`, and `prop`, the share of the row's group (or of all rows without groups)
- `geom_histogram` and `geom_freqpoly`: `count`, `density`, and `ncount` and `ndensity`, which have
  a maximum of 1 in each group
- `geom_bin_2d`: `count`
- `geom_count`: `n`

# Examples

```julia
penguins = penguins_data();

ggplot(penguins, @aes(x = species, y = after_stat(prop))) + geom_bar()

ggplot(penguins, @aes(x = bill_length_mm, y = after_stat(density))) + geom_histogram()

ggplot(penguins, @aes(x = bill_length_mm, fill = after_stat(count))) + geom_histogram()

# calculations
ggplot(penguins, @aes(x = species, y = after_stat(100 * prop))) + geom_bar()
ggplot(penguins, aes(x = :species, y = after_stat(:prop => (p -> 100 .* p)))) + geom_bar()
```
"""
after_stat(column::Union{Symbol,AbstractString}) = Symbol(column) => AfterStat(identity)
after_stat(calculation::Pair) = calculation.first => AfterStat(calculation.second)

# a calculation, and the expression that it was written as
struct Labelled <: Function
    f::Any
    label::String
end

(l::Labelled)(args...) = l.f(args...)

"""
Internal function. The title of the axis or legend of an aesthetic, unless another one is chosen: the
name of the column, the expression for a calculation, or the name of the aesthetic for a constant.
"""
function aes_title(mapping::Pair, name)
    cols, f = source_columns(mapping), last(mapping)
    isempty(cols) && return string(name)
    f isa AfterStat && (f = f.f)
    return f isa Labelled ? f.label : join(string.(cols), ", ")
end

is_after_stat(mapping::Pair) = last(mapping) isa AfterStat
source_columns(mapping::Pair) = Symbol.(first(mapping) isa AbstractVector ? first(mapping) : [first(mapping)])

"""
Internal function. Adds the aesthetics that are mapped with `after_stat` to the results of a statistic.
`makie_names` translates the names of the aesthetics.
"""
function apply_after_stat!(df::DataFrame, stat_aes, makie_names, geom_name)
    # all of them are calculated from the results, and not from each other
    new = map(collect(stat_aes)) do (name, mapping)
        cols = source_columns(mapping)
        missed = setdiff(cols, propertynames(df))
        isempty(missed) || throw(ArgumentError(
            "after_stat($(join(missed, ", "))) can't be used in $geom_name, which calculates: " *
            join(setdiff(propertynames(df), _internal_geom_options, [:color, :stack, :dodge]) ∪ intersect([:y], propertynames(df)), ", ")))
        get(makie_names, name, name) => last(mapping)((df[!, c] for c in cols)...)
    end
    for (name, values) in new
        df[!, name] = values isa AbstractVector ? values : fill(values, nrow(df))
    end
    return df
end

# issue 194
@testitem "after_stat" setup=[TidierPlotsSetup] begin
    first_axis(x) = x isa Makie.BlockSpec ? x : first_axis(x.content[1][2])
    drawn(p) = first_axis(TidierPlots.as_GridLayout(p)).plots
    df = DataFrame(x=["a", "a", "a", "b"], g=["u", "u", "v", "v"], v=[1.0, 1, 2, 3])
    bars = ggplot(df, aes(x=:x))

    @test drawn(bars + geom_bar(aes(y=after_stat(:count))))[1].args[2] == [3, 1]
    @test drawn(bars + geom_bar(aes(y=after_stat(:prop))))[1].args[2] == [0.75, 0.25]
    @test drawn(bars + geom_bar(@aes(y = after_stat(prop))))[1].args[2] == [0.75, 0.25]
    @test drawn(bars + geom_bar(@aes(y = after_stat(100 * prop))))[1].args[2] == [75, 25]
    @test drawn(bars + geom_bar(@aes(y = after_stat(count / sum(count)))))[1].args[2] == [0.75, 0.25]
    @test drawn(ggplot(df, aes(y=:x, x=after_stat(:prop))) + geom_bar())[1].args[2] == [0.75, 0.25]
    # in each group
    grouped = drawn(bars + geom_bar(aes(fill=:g, y=after_stat(:prop)), position="dodge"))
    @test sort(reduce(vcat, [collect(q.args[2]) for q in grouped])) == [0.5, 0.5, 1]

    h = ggplot(df, aes(x=:v))
    edges = [0.5, 1.5, 3.5]
    @test drawn(h + geom_histogram(aes(y=after_stat(:count)), bins=edges))[1].args[2] == [2, 2]
    @test drawn(h + geom_histogram(aes(y=after_stat(:density)), bins=edges))[1].args[2] == [0.5, 0.25]
    @test drawn(h + geom_histogram(aes(y=after_stat(:ndensity)), bins=edges))[1].args[2] == [1, 0.5]
    @test drawn(h + geom_histogram(aes(y=after_stat(:density)), bins=edges))[1].args[2] ==
          drawn(h + geom_histogram(bins=edges, normalization=:pdf))[1].args[2]
    @test drawn(h + geom_freqpoly(aes(y=after_stat(:ncount)), bins=edges))[1].args[2] == [0, 1, 1, 0]

    # colors get a colorbar that is named after the value
    p = ggplot(penguins, @aes(x = bill_length_mm, fill = after_stat(count))) + geom_histogram()
    @test TidierPlots.as_GridLayout(p).content[2][2].content[1][2].kwargs[:label] == "count"
    @test plot_will_render(p + facet_wrap(:species))
    @test plot_will_render(ggplot(penguins, @aes(x = species, fill = after_stat(count))) + geom_bar())
    @test plot_will_render(ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_bin_2d(@aes(fill = after_stat(sqrt(count)))))
    @test plot_will_render(ggplot(penguins, @aes(x = species, y = island)) + geom_count(@aes(color = after_stat(n))))

    # a column of the data with the same name is not used, and mistakes are explained
    named = DataFrame(v=[1.0, 1, 2, 3], count=[9, 9, 9, 9])
    @test drawn(ggplot(named, aes(x=:v, y=after_stat(:count))) + geom_histogram(bins=edges))[1].args[2] == [2, 2]
    @test_throws "count" draw_ggplot(h + geom_histogram(aes(y=after_stat(:nonsense))))
end
