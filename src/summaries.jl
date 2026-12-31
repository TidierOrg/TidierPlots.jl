# summaries of y at every value of x, or of z in every cell of a grid

_interval(y, lo, hi) = (y=Float64(y), ymin=Float64(lo), ymax=Float64(hi))

"""
    mean_se(x; mult = 1)

The mean, and `mult` standard errors below and above it, as `(; y, ymin, ymax)`. For the `fun_data` of [`stat_summary`](@ref).
See also [`mean_cl_normal`](@ref), [`mean_cl_boot`](@ref), [`mean_sdl`](@ref) and [`median_hilow`](@ref).

# Examples

```julia
mean_se([1, 2, 3, 4])
```
"""
function mean_se(x; mult=1)
    x = collect(skipmissing(x))
    m, se = Statistics.mean(x), length(x) > 1 ? Statistics.std(x) / sqrt(length(x)) : NaN
    return _interval(m, m - mult * se, m + mult * se)
end

"""
    mean_cl_normal(x; conf_int = 0.95)

The mean and its confidence interval, from a t distribution.
"""
function mean_cl_normal(x; conf_int=0.95)
    x = collect(skipmissing(x))
    n = length(x)
    n > 1 || return _interval(Statistics.mean(x), NaN, NaN)
    return mean_se(x; mult=quantile(TDist(n - 1), (1 + conf_int) / 2))
end

"""
    mean_cl_boot(x; conf_int = 0.95, B = 1000, rng = Random.Xoshiro(1))

The mean and its confidence interval, from `B` samples of the data with replacement. Give another `rng` for other samples.
"""
function mean_cl_boot(x; conf_int=0.95, B=1000, rng=Random.Xoshiro(1))
    x = collect(skipmissing(x))
    n = length(x)
    means = [sum(x[rand(rng, 1:n)] for _ in 1:n) / n for _ in 1:B]
    return _interval(Statistics.mean(x), quantile(means, (1 - conf_int) / 2), quantile(means, (1 + conf_int) / 2))
end

"""
    mean_sdl(x; mult = 2)

The mean, and `mult` standard deviations below and above it.
"""
function mean_sdl(x; mult=2)
    x = collect(skipmissing(x))
    m, s = Statistics.mean(x), length(x) > 1 ? Statistics.std(x) : NaN
    return _interval(m, m - mult * s, m + mult * s)
end

"""
    median_hilow(x; conf_int = 0.95)

The median, and the quantiles with a share `conf_int` of the data between them.
"""
function median_hilow(x; conf_int=0.95)
    x = collect(skipmissing(x))
    return _interval(quantile(x, 0.5), quantile(x, (1 - conf_int) / 2), quantile(x, (1 + conf_int) / 2))
end

const _summaries = Dict{String,Function}("mean" => Statistics.mean, "median" => Statistics.median, "min" => minimum, "minimum" => minimum,
    "max" => maximum, "maximum" => maximum, "sum" => sum, "length" => length, "std" => Statistics.std, "sd" => Statistics.std,
    "var" => Statistics.var, "mean_se" => mean_se, "mean_cl_normal" => mean_cl_normal, "mean_cl_boot" => mean_cl_boot,
    "mean_sdl" => mean_sdl, "median_hilow" => median_hilow)

summary_function(f) = f
function summary_function(name::Union{AbstractString,Symbol})
    return get(_summaries, string(name)) do
        throw(ArgumentError("There is no summary function \"$name\". Use a function, or one of $(join(sort(collect(keys(_summaries))), ", "))"))
    end
end

const _summary_options = [:fun, :fun_data, :fun_min, :fun_max, :fun_args]

# the results of the functions of a summary, as a table with one row
function summarize_values(values_, args_dict; transform_back=identity)
    f(k) = summary_function(get(args_dict, k, nothing))
    extra = NamedTuple(pairs(something(get(args_dict, :fun_args, nothing), (;))))
    single = Dict{Symbol,Any}(k => f(o) for (o, k) in (:fun => :y, :fun_min => :ymin, :fun_max => :ymax) if !isnothing(f(o)))
    everything = f(:fun_data)
    isnothing(everything) && isempty(single) && (everything = mean_se)
    out = Dict{Symbol,Any}()
    if !isnothing(everything)
        result = everything(values_; extra...)
        result isa Union{NamedTuple,AbstractDict,DataFrameRow,AbstractDataFrame} ||
            throw(ArgumentError("fun_data should return a NamedTuple such as (y = ..., ymin = ..., ymax = ...), not a $(typeof(result)). Use fun for a function that returns a number."))
        result isa AbstractDataFrame && (result = only(eachrow(result)))
        for (k, v) in pairs(result)
            out[Symbol(k)] = v
        end
    end
    for (k, g) in single
        out[k] = isnothing(everything) ? g(values_; extra...) : g(values_)
    end
    for (k, v) in out
        k in _y_positions && v isa Real && (out[k] = transform_back(Float64(v)))
    end
    # without a range, the summary is a point
    if haskey(out, :y)
        get!(out, :ymin, out[:y])
        get!(out, :ymax, out[:y])
    end
    return DataFrame(out)
end

function compute_summary(aes_dict, args_dict, required_aes, plot_data)
    f, inverse = scale_functions(args_dict, :y)
    data = on_scale(plot_data, :y, f)
    grouped((d, args) -> summarize_values(d.y, args; transform_back=inverse); by_x=true)(aes_dict, args_dict, required_aes, data)
end

function compute_summary_bin(aes_dict, args_dict, required_aes, plot_data)
    _is_discrete(plot_data.x) && return compute_summary(aes_dict, args_dict, required_aes, plot_data)
    o = Dict(k => pop!(args_dict, k, nothing) for k in (:breaks, :bins, :binwidth, :center, :boundary))
    fx, back = scale_functions(args_dict, :x)
    data = on_scale(plot_data, :x, fx)
    breaks = o[:breaks] isa Function ? o[:breaks](back.(extrema(data.x))) : o[:breaks]
    edges = bin_edges(extrema(data.x); bins=isnothing(breaks) ? something(o[:bins], 30) : fx.(sort(collect(breaks))),
        binwidth=o[:binwidth], center=o[:center], boundary=o[:boundary])
    bin = bin_index(data.x, edges)
    data.__bin = bin
    data = data[bin.>0, :]
    lo, hi = back.(edges[data.__bin]), back.(edges[data.__bin.+1])
    data.x = (lo .+ hi) ./ 2
    a, r, req, out = compute_summary(aes_dict, args_dict, required_aes, select(data, Not(:__bin)))
    widths = Dict(zip(data.x, hi .- lo))
    out.width = [widths[x] for x in out.x]
    return a, r, req, out
end

# a summary of z for each cell. `find` returns the number of the cell for each row, and `place` its center and size
function summary_of_cells(cells_of)
    return function (aes_dict, args_dict, required_aes, plot_data)
        cell, place = cells_of(args_dict, plot_data)
        f = summary_function(pop!(args_dict, :fun, Statistics.mean))
        extra = NamedTuple(pairs(something(pop!(args_dict, :fun_args, nothing), (;))))
        drop = pop!(args_dict, :drop, true)
        cells = DataFrame(cell=cell, z=plot_data.z, group=plot_data.group)
        out = combine(groupby(cells, [:cell, :group]; sort=true), :z => (z -> f(z; extra...)) => :value)
        drop && (out = out[.!(ismissing.(out.value) .| isequal.(out.value, NaN)), :])
        places = place.(out.cell)
        for (i, k) in enumerate((:x, :y, :width, :height))
            out[!, k] = Float64[p[i] for p in places]
        end
        return (aes_dict, args_dict, required_aes, select!(out, Not(:cell)))
    end
end

function rectangle_cells(args_dict, plot_data)
    bins, binwidth, breaks = pop!(args_dict, :bins, 30), pop!(args_dict, :binwidth, nothing), pop!(args_dict, :breaks, nothing)
    each(v, i) = v isa Union{Tuple,AbstractVector} ? v[i] : v
    edges = map(enumerate((:x, :y))) do (i, col)
        r = args_dict[:data_range][col]
        given = breaks isa AbstractDict || breaks isa NamedTuple ? get(breaks, col, nothing) : breaks
        !isnothing(given) ? bin_edges(r; bins=sort(collect(given))) :
        isnothing(binwidth) ? bin_edges(r; bins=each(bins, i)) : bin_edges(r; binwidth=each(binwidth, i), boundary=0)
    end
    e, f = edges
    middle(v, i) = (v[i] + v[i+1]) / 2
    return collect(zip(bin_index(plot_data.x, e), bin_index(plot_data.y, f))),
    ((i, j),) -> i == 0 || j == 0 ? (NaN, NaN, NaN, NaN) : (middle(e, i), middle(f, j), e[i+1] - e[i], f[j+1] - f[j])
end

function hexagon_cells(args_dict, plot_data)
    bins, binwidth = pop!(args_dict, :bins, 30), pop!(args_dict, :binwidth, nothing)
    each(v, i) = v isa Union{Tuple,AbstractVector} ? v[i] : v
    (x0, w), (y0, h) = map(enumerate((:x, :y))) do (i, col)
        lo, hi = Float64.(args_dict[:data_range][col])
        (lo, !isnothing(binwidth) ? Float64(each(binwidth, i)) : hi > lo ? (hi - lo) / each(bins, i) : 1.0)
    end
    return hex_index(plot_data.x, plot_data.y, x0, y0, w, h),
    ((i, j),) -> (x0 + w * (i + (isodd(j) ? 0.5 : 0.0)), y0 + h * j, w, 4 / 3 * h)
end

# hexagons from their center and size
function compute_hexagons(aes_dict, args_dict, required_aes, plot_data)
    size(k) = hasproperty(plot_data, k) ? plot_data[!, k] : fill(pop!(args_dict, k, args_dict[:data_resolution][k == :width ? :x : :y]), nrow(plot_data))
    w, h = size(:width), size(:height)
    plot_data.points = [hexagon((0, 0), x, y, a, 3 / 4 * b) for (x, y, a, b) in zip(plot_data.x, plot_data.y, w, h)]
    return (aes_dict, args_dict, ["points"], select!(plot_data, Not(intersect([:x, :y, :width, :height], propertynames(plot_data)))))
end

geom_hexagons = geom_template("geom_hexagons", ["x", "y"], :Poly; post_function=compute_hexagons,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor, :linewidth => :strokewidth))

const _cell_options = [:fun, :fun_args, :bins, :binwidth, :breaks, :drop]

define_stat("summary", Statistic(compute_summary, "pointrange", [:x, :y]; orientation=:category, options=_summary_options), """
    stat_summary(aes(...); fun_data = mean_se, geom = "pointrange", ...)
    stat_summary(aes(...); fun, fun_min, fun_max, geom = "pointrange", ...)
    stat_summary(plot::GGPlot, aes(...); ...)

Draw a summary of `y` at every value of `x`, for each group, with any geom.

# Optional Arguments

- `fun_data`: a function that gets the values of `y`, and returns the aesthetics to draw, such as
  `(y = 1, ymin = 0, ymax = 2)`. There are [`mean_se`](@ref) (the default), [`mean_cl_normal`](@ref), [`mean_cl_boot`](@ref),
  [`mean_sdl`](@ref) and [`median_hilow`](@ref)
- `fun`, `fun_min`, `fun_max`: functions that return one number, for `y`, `ymin` and `ymax`
- `fun_args`: a NamedTuple with other arguments of the function, such as `(conf_int = 0.9,)`
- `geom`: "pointrange" (default), "point", "line", "col", "errorbar", "crossbar", "ribbon" or any other geom
- options of the geom

Functions can also be given by their names. They get the values on the scale of the axis: for a logarithmic scale, the mean of
the logarithms is shown. Use `coord_trans` to change the axis after the summary has been calculated.

# Examples

```julia
penguins = penguins_data();
using Statistics
p = ggplot(penguins, @aes(x = species, y = body_mass_g))

p + geom_point() + stat_summary(fun_data = mean_cl_boot, color = "red")
p + stat_summary(fun = mean, geom = "col") + stat_summary(geom = "errorbar", width = 0.3)
p + stat_summary(@aes(color = sex, group = sex), fun = median, geom = "line")
```
""")

define_stat("summary_bin", Statistic(compute_summary_bin, "pointrange", [:x, :y]; orientation=:category,
        options=[_summary_options; :breaks; :bins; :binwidth; :center; :boundary]), """
    stat_summary_bin(aes(...); bins = 30, geom = "pointrange", ...)
    stat_summary_bin(plot::GGPlot, aes(...); ...)

Draw a summary of `y` in each bin of `x`. The bins are given by `bins`, `binwidth` or `breaks`, with `center` or `boundary`, as
in [`geom_histogram`](@ref). For the functions, see [`stat_summary`](@ref).

# Examples

```julia
using Statistics
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = body_mass_g)) + stat_summary_bin(fun = mean, geom = "col", bins = 10)
```
""")

for (name, cells, geom, shape) in (("summary_2d", rectangle_cells, "tile", "rectangle"), ("summary_hex", hexagon_cells, "hex", "hexagon"))
    define_stat(name, Statistic(summary_of_cells(cells), geom, [:x, :y, :z]; defaults=Dict(:fill => :value), options=_cell_options), """
        stat_$name(aes(...); fun = mean, bins = 30, ...)
        stat_$name(plot::GGPlot, aes(...); ...)

    Divide the plot into $(shape)s, and show a summary of `z` in each of them with their color. The calculated variable is `value`.

    # Optional Arguments

    - `fun`: a function that gets the values of `z` and returns a number. The default is the mean
    - `fun_args`: a NamedTuple with other arguments of the function
    - `bins`, `binwidth`: the number or size of the $(shape)s: one number, or a tuple for each axis
    - `drop=true`: leave out $(shape)s with a result that is missing
    - options of the geom

    # Examples

    ```julia
    penguins = penguins_data();
    ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, z = body_mass_g)) + stat_$name(bins = 10)
    ```
    """)
end
const stat_summary2d = stat_summary_2d

# issue 225
@testitem "stat_summary" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    mean_(x) = sum(x) / length(x)

    x = [2.0, 4, 4, 5, 10]
    m, se = 5, sqrt(36 / 4 / 5) # the squares sum to 36
    @test all(values(mean_se(x)) .≈ (m, m - se, m + se))
    @test all(values(mean_se(x; mult=2)) .≈ (m, m - 2se, m + 2se))
    @test mean_cl_normal(x).ymax ≈ m + 2.776445 * se atol = 1e-5
    @test mean_sdl(x).ymin ≈ m - 2 * 3
    @test median_hilow(x; conf_int=0.5) == (y=4, ymin=4, ymax=5)
    boot = mean_cl_boot(x)
    @test boot.y == 5 && 2.5 < boot.ymin < 5 < boot.ymax < 8 && boot == mean_cl_boot(x)

    df = DataFrame(x=repeat(["a", "b"], inner=5), y=[x; x .+ 1], g=repeat(["u", "v"], 5))
    p = ggplot(df, @aes(x, y))
    range_, point = drawn(p + stat_summary())
    @test point.args[2] ≈ [5, 6]
    @test range_.args[2] ≈ [m - se, m + 1 - se]
    @test drawn(p + stat_summary(fun=mean_, geom="col"))[1].args[2] ≈ [5, 6]
    @test drawn(p + stat_summary(fun="median", geom="line"))[1].args[2] == [4, 5]
    @test drawn(p + geom_point(stat="summary", fun=maximum))[1].args[2] == [10, 11]
    three = drawn(p + stat_summary(fun=mean_, fun_min=minimum, fun_max=maximum))
    @test three[1].args[2] == [2, 3] && three[1].args[3] == [10, 11]
    @test drawn(p + stat_summary(fun_data=mean_se, fun_args=(mult=2,)))[1].args[3] ≈ [m + 2se, m + 1 + 2se]
    @test drawn(p + stat_summary(fun_data=v -> (y=1, ymin=0, ymax=2)))[1].args[3] == [2, 2]
    # on the scale of the axis
    @test drawn(p + stat_summary(fun=mean_, geom="point") + scale_y_log10())[1].args[2][1] ≈ 10^mean_(log10.(x))
    # sideways
    @test drawn(ggplot(df, @aes(x = y, y = x)) + stat_summary(fun=mean_, geom="point"))[1].args[1] ≈ [5, 6]

    bins = drawn(ggplot(DataFrame(x=[1, 2, 6, 7], y=[1, 3, 5, 9]), @aes(x, y)) + stat_summary_bin(fun=mean_, geom="col", breaks=[0, 5, 10]))[1]
    @test bins.args[1] == [2.5, 7.5] && bins.args[2] == [2, 7]

    d = DataFrame(x=[1, 1, 9], y=[1, 1, 9], z=[2, 4, 10])
    text = drawn(ggplot(d, @aes(x, y, z = z)) + stat_summary_2d(@aes(label = after_stat(value)), geom="text", bins=2))[1]
    @test text.kwargs[:text] == ["3.0", "10.0"]
    @test drawn(ggplot(d, @aes(x, y, z = z)) + stat_summary_2d(@aes(label = after_stat(value)), fun=sum, geom="text", bins=2))[1].kwargs[:text] == ["6", "10"]

    mass = ggplot(penguins, @aes(species, body_mass_g))
    bills = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm, z = body_mass_g))
    for q in (mass + stat_summary(fun_data="mean_cl_boot", color="red", linewidth=2, size=20), mass + stat_summary(geom="errorbar", width=0.2),
        mass + stat_summary(geom="crossbar", width=0.5), mass + stat_summary(@aes(fill = sex), geom="col", position="dodge"),
        mass + stat_summary(@aes(color = sex, group = sex), geom="line", fun=mean_) + facet_wrap(:island),
        bills + stat_summary_2d(bins=8), bills + stat_summary_hex(bins=8), bills + stat_summary_hex(bins=8) + facet_wrap(:species),
        ggplot(penguins, @aes(bill_length_mm, body_mass_g)) + stat_summary_bin(geom="ribbon", bins=8))
        @test plot_will_render(q)
    end
    @test_throws "no summary function" draw_ggplot(mass + stat_summary(fun="nope"))
    @test_throws "fun_data" draw_ggplot(mass + stat_summary(fun_data=mean_))
end
