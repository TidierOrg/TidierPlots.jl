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
- `geom_density`: `density`, `count`, `scaled`, `ndensity`, `wdensity`, `n`
- `geom_bin_2d` and `geom_hex`: `count`, `density`, `ncount`, `ndensity`
- `geom_count`: `n`, and `prop`, the share of the group
- `geom_boxplot`: `ymin`, `lower`, `middle`, `upper`, `ymax`, `notchlower`, `notchupper`
- `geom_violin`: `n`
- `geom_smooth`: `ymin`, `ymax`, `se`
- `geom_contour`, `geom_density_2d`, and their filled versions: `level`, `nlevel` and others
- `stat_ecdf`: `ecdf`, `n`
- `geom_qq`: `sample`, `theoretical`, and `geom_qq_line`: `slope`, `intercept`

See [`after_scale`](@ref), [`stage`](@ref) and [`from_theme`](@ref) for other ways to evaluate aesthetics.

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

# marks the function of an aesthetic that is evaluated after the scales have been applied
struct AfterScale <: Function
    f::Any
end

(a::AfterScale)(args...) = a.f(args...)

"""
    after_scale(aesthetic)
    after_scale(aesthetics => function)

Use the result of the scale of another aesthetic, such as its colors, in `aes` or `@aes`. The aesthetic has no legend.

# Examples

```julia
using Makie
penguins = penguins_data();

# boxes with a transparent version of the color of their lines
ggplot(penguins, @aes(x = species, y = body_mass_g, color = species, fill = after_scale(RGBAf(color, 0.3)))) +
    geom_boxplot()
```
"""
after_scale(aesthetic::Union{Symbol,AbstractString}) = Symbol(aesthetic) => AfterScale(identity)
after_scale(calculation::Pair) = calculation.first => AfterScale(calculation.second)

# an aesthetic with more than one value. As a function, it is the first one
struct Staged <: Function
    f::Any
    after_stat::Union{Nothing,Pair}
    after_scale::Union{Nothing,Pair}
end

(s::Staged)(args...) = s.f(args...)

"""
    stage(start; after_stat, after_scale)

Give an aesthetic different values before the statistic of a layer, after it, and after the scales have been applied. Each of
them is a column, or a calculation as in [`aes`](@ref).

# Examples

```julia
using Makie
penguins = penguins_data();

# a transparent version of the color that the scale chose
ggplot(penguins, @aes(x = species, y = body_mass_g)) +
    geom_boxplot() +
    geom_boxplot(@aes(fill = stage(species, after_scale = RGBAf(fill, 0.5))))
```
"""
stage(start; after_stat=nothing, after_scale=nothing) =
    stage_mapping(as_mapping(start); after_stat=as_mapping(after_stat), after_scale=as_mapping(after_scale))

as_mapping(::Nothing) = nothing
as_mapping(p::Pair) = p
as_mapping(s::Union{Symbol,AbstractString}) = Symbol(s) => identity
as_mapping(value) = Symbol[] => (() -> value)

function stage_mapping(start; after_stat=nothing, after_scale=nothing)
    isnothing(start) || return first(start) => Staged(last(start), after_stat, after_scale)
    isnothing(after_stat) || return first(after_stat) => AfterStat(Staged(last(after_stat), nothing, after_scale))
    isnothing(after_scale) && throw(ArgumentError("stage needs at least one value"))
    return TidierPlots.after_scale(after_scale)
end

# the parts of a mapping that are evaluated later
stat_stage(m::Pair) = last(m) isa AfterStat ? m : last(m) isa Staged && !isnothing(last(m).after_stat) ?
                      first(last(m).after_stat) => AfterStat(last(last(m).after_stat)) : nothing
function scale_stage(m::Pair)
    f = last(m)
    f isa AfterScale && return m
    f isa AfterStat && (f = f.f)
    return f isa Staged && !isnothing(f.after_scale) ? first(f.after_scale) => AfterScale(last(f.after_scale)) : nothing
end

# a value of the theme, which is the same for the whole layer
struct FromTheme <: Function
    name::Symbol
end

(f::FromTheme)() = f.name

"""
    from_theme(name)

Use a value of the theme of the plot for a whole layer: `ink`, `paper`, `accent`, `linewidth`, `borderwidth`, `pointsize`,
`fontsize`, `family`, `linetype` or `pointshape`. They are set with `theme(geom = element_geom(...))`.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, fill = from_theme(accent))) + geom_histogram()
```
"""
function from_theme(name::Union{Symbol,AbstractString})
    Symbol(name) in keys(_geom_theme) ||
        throw(ArgumentError("There is no $name in the theme. Use one of $(join(sort(collect(keys(_geom_theme))), ", "))"))
    return Symbol[] => FromTheme(Symbol(name))
end

const _geom_theme = Dict{Symbol,Any}(:ink => "black", :paper => "white", :accent => "#3366FF", :linewidth => 1.5,
    :borderwidth => 1, :pointsize => 9, :fontsize => 14, :family => "sans", :linetype => "solid", :pointshape => "circle")

"""
Internal function. Calculates the aesthetics that depend on the results of scales, in the data that is drawn. `constants` are the
options of the layer.
"""
function apply_after_scale!(drawn::DataFrame, scale_aes, makie_names, constants, geom_name)
    makie(k) = get(makie_names, k, k)
    points = geom_name in _point_geoms
    function value(name)
        k = points && name in (:color, :colour) && hasproperty(drawn, :strokecolor) ? :strokecolor : makie(name)
        hasproperty(drawn, k) && return drawn[!, k]
        haskey(constants, k) && return fill(constants[k], nrow(drawn))
        k in _color_aes && return fill(RGB(0, 0, 0), nrow(drawn))
        throw(ArgumentError("after_scale($name) can't be used in $geom_name, because $name is not an aesthetic of this layer."))
    end
    clean(c) = c isa Tuple ? Makie.to_color(c) : c
    new = [name => last(mapping)((clean.(value(c)) for c in source_columns(mapping))...) for (name, mapping) in scale_aes]
    for (name, values) in new
        # points are outlined if they have a fill
        points && name == :fill && !hasproperty(drawn, :strokecolor) && hasproperty(drawn, :color) && (drawn.strokecolor = drawn.color)
        values = values isa AbstractVector ? values : fill(values, nrow(drawn))
        k = points && name == :fill ? :color : makie(name)
        k in _color_aes && eltype(values) <: Union{AbstractString,Symbol} && (values = Makie.to_color.(values))
        drawn[!, k] = values
    end
    return drawn
end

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
    f isa Staged && (f = f.f)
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

# issue 237
@testitem "after_scale, stage and from_theme" setup=[TidierPlotsSetup] begin
    first_axis(x) = x isa Makie.BlockSpec ? x : first_axis(x.content[1][2])
    drawn(p) = first_axis(TidierPlots.as_GridLayout(p)).plots
    alpha(c) = Makie.to_color(c).alpha

    # fills that depend on the color
    p = ggplot(penguins, @aes(species, body_mass_g))
    boxes = drawn(p + geom_boxplot(@aes(color = species, fill = after_scale(RGBA(color, 0.25)))))
    @test all(b -> alpha(b.kwargs[:color]) ≈ 0.25, boxes)
    @test all(b -> RGB(Makie.to_color(b.kwargs[:color])) ≈ RGB(Makie.to_color(b.kwargs[:strokecolor])), boxes)
    faded = drawn(p + geom_bar(@aes(x = species, fill = stage(species, after_scale = RGBAf(fill, 0.5))), inherit_aes=false))
    @test all(c -> alpha(c) ≈ 0.5, only(faded).kwargs[:color])
    points = drawn(p + geom_point(aes(color=:species, fill=after_scale(:color => (c -> RGBA.(c, 0.1))))))
    @test all(q -> alpha(q.kwargs[:color] isa AbstractVector ? first(q.kwargs[:color]) : q.kwargs[:color]) ≈ 0.1, points)
    @test plot_will_render(p + geom_point(aes(color=:species, fill=after_scale(:color => (c -> RGBA.(c, 0.1))))))

    # another value after the statistic
    b = only(drawn(ggplot(penguins, @aes(species, y = stage(after_stat = count / 2))) + geom_bar()))
    @test sum(b.args[2]) == nrow(penguins) / 2
    s = drawn(ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) +
        geom_smooth(@aes(y = stage(bill_depth_mm, after_stat = ymax)), method="lm", se=false))
    band = drawn(ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_smooth(method="lm"))
    @test only(s).args[2] ≈ band[1].args[3]

    # calculated variables
    counts = drawn(ggplot(penguins, @aes(species, island)) + geom_count(@aes(size = after_stat(prop), group = 1)) + scale_size_identity())
    @test sum(only(counts).kwargs[:markersize]) ≈ 1
    for v in (:density, :ncount, :ndensity), g in (geom_bin_2d, geom_hex)
        @test plot_will_render(ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + g(aes(fill=after_stat(v)), bins=5))
    end
    @test plot_will_render(p + geom_boxplot(@aes(fill = after_stat(middle))))
    @test plot_will_render(ggplot(penguins, @aes(body_mass_g)) + stat_ecdf(@aes(y = after_stat(1 - ecdf))))
    detrended = drawn(ggplot(penguins, @aes(sample = body_mass_g)) + geom_qq(@aes(y = after_stat(sample - theoretical))))
    @test only(detrended).args[2] ≈ sort(penguins.body_mass_g) .- only(detrended).args[1]

    # the theme
    h = drawn(ggplot(penguins, @aes(body_mass_g, fill = from_theme(accent))) + geom_histogram())
    @test RGB(Makie.to_color(only(h).kwargs[:color])) ≈ RGB(0.2, 0.4, 1) atol = 0.01
    @test_throws ArgumentError from_theme(:nope)
end
