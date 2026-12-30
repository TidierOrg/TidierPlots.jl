# layers that draw a function. They have no data of their own, so the range of x comes from the rest of the plot

"""
Internal function. Gives the layers with `stat = "function"` their data: the values of the function over the range of the
x-axis, which are the limits, or the range of the other layers.
"""
function evaluate_functions(plot::GGPlot, limits, opt)
    is_function(g) = string(get(g.args, "stat", "")) == "function"
    any(is_function, plot.geoms) || return plot
    a, b = limits isa Union{Tuple,AbstractVector} && length(limits) == 2 ? limits : (nothing, nothing)
    if isnothing(a) || isnothing(b)
        found = Float64[]
        for (aes, data) in vcat([(get(g.args, "inherit_aes", true) ? merge(plot.default_aes, g.aes) : g.aes, something(g.data, plot.data, Some(nothing)))
                                 for g in plot.geoms if !is_function(g)], [(plot.default_aes, plot.data)])
            isnothing(data) && continue
            for k in intersect(keys(aes), _x_positions)
                (last(aes[k]) isa Union{AfterStat,AfterScale,FromTheme} || !all(c -> hasproperty(data, c), source_columns(aes[k]))) && continue
                values_ = collect(skipmissing(evaluate_aes(aes[k], data)))
                isempty(values_) || !(first(values_) isa Union{Real,Dates.TimeType}) || append!(found, extrema(date_number.(values_)))
            end
        end
        lo, hi = isempty(found) ? (0.0, 1.0) : extrema(found)
        a, b = something(a, lo), something(b, hi)
    end
    f = get(opt, :xscale, identity)
    back = f === identity ? identity : something(Makie.inverse_transform(f), identity)

    geoms = map(plot.geoms) do g
        is_function(g) || return g
        args = copy(g.args)
        delete!(args, "stat")
        fun = pop!(args, "fun", nothing)
        isnothing(fun) && throw(ArgumentError("$(args["geom_name"]) needs a function: fun = ..."))
        extra = pop!(args, "args", (;))
        lo, hi = date_number.(pop!(args, "xlim", (a, b)))
        n = Int(pop!(args, "n", 101))
        x = back.(range(f(float(lo)), f(float(hi)); length=n))
        call(v) = extra isa Union{NamedTuple,AbstractDict} ? fun(v; NamedTuple(pairs(extra))...) : fun(v, extra...)
        data = DataFrame(x=x, y=[Float64(something(call(v), NaN)) for v in x])
        # other aesthetics are constants, such as the name of the function
        aes = Dict{Symbol,Pair}(k => v for (k, v) in g.aes if isempty(source_columns(v)) || last(v) isa Union{AfterStat,AfterScale})
        aes[:x], aes[:y] = :x => identity, :y => identity
        for (k, v) in aes
            last(v) isa AfterStat && (aes[k] = first(v) => last(v).f)
        end
        args["inherit_aes"] = false
        return Geom(aes, args, g.required_aes, g.special_aes, data, g.visual, g.axis_options, g.pre_function, g.post_function, g.grouping_aes)
    end
    return GGPlot(geoms, plot.default_aes, plot.data, plot.axis_options, plot.theme, plot.facet_options)
end

"""
    geom_function(; fun, xlim, n = 101, args, ...)
    geom_function(plot::GGPlot; fun, ...)
    stat_function(; fun, geom = "line", ...)

Draw a function as a continuous line. The function is evaluated at evenly spaced values along the x-axis, and the results are
connected.

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`, `linetype`, `linewidth`: constants, such as `@aes(color = "normal")`, to show the function in the legend

# Optional Arguments

- `fun`: a function of one number, such as `sin` or `x -> x^2`
- `xlim`: the range over which the function is evaluated, as a tuple. The default is the range of the x-axis: its limits, or the
  range of the other layers
- `n=101`: the number of values
- `args`: other arguments of the function: a NamedTuple of keyword arguments, or a tuple of positional ones
- `geom`: of `stat_function`, any geom that needs `x` and `y`
- options of the geom, such as `color` / `colour`, `linewidth` and `linetype`

# Examples

```julia
using Distributions

ggplot(DataFrame(x = randn(100)), @aes(x = x)) +
    geom_density() +
    geom_function(fun = x -> pdf(Normal(), x), color = "red")

ggplot() + xlim(-5, 5) + geom_function(fun = sin)

ggplot() + xlim(-5, 5) +
    geom_function(@aes(color = "sine"), fun = sin) +
    geom_function(@aes(color = "cosine"), fun = cos)

ggplot() + xlim(0, 5) + stat_function(fun = exp, geom = "point", n = 20)
```
"""
geom_function(args...; kwargs...) = stat_function(args...; kwargs...)
geom_function(plot::GGPlot, args...; kwargs...) = plot + geom_function(args...; kwargs...)

function stat_function(args...; geom="line", kwargs...)
    # the function can be the first argument
    i = findfirst(a -> a isa Function, args)
    isnothing(i) || return stat_function((a for (j, a) in enumerate(args) if j != i)...; geom, fun=args[i], kwargs...)
    return geom_by_name(geom)(args...; stat="function", kwargs...)
end
stat_function(plot::GGPlot, args...; kwargs...) = plot + stat_function(args...; kwargs...)

@doc (@doc geom_function) stat_function

# issue 216
@testitem "geom_function" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    line = only(drawn(ggplot() + xlim(-5, 5) + geom_function(fun=sin)))
    @test extrema(line.args[1]) == (-5, 5) && length(line.args[1]) == 101
    @test line.args[2] ≈ sin.(line.args[1])
    @test extrema(only(drawn(ggplot() + geom_function(fun=sin))).args[1]) == (0, 1)
    @test only(drawn(ggplot() + geom_function(sin, xlim=(0, 2), n=3))).args[1] == [0, 1, 2]

    # the range of the data, and other arguments
    p = ggplot(penguins, @aes(x = bill_length_mm)) + geom_density()
    f(x; mean=0) = exp(-(x - mean)^2 / 2) / sqrt(2pi)
    curve = drawn(p + geom_function(fun=f, args=(mean=45,), color="red"))[end]
    @test collect(extrema(curve.args[1])) ≈ collect(extrema(penguins.bill_length_mm))
    @test maximum(curve.args[2]) ≈ 1 / sqrt(2pi) rtol = 0.02
    @test only(drawn(ggplot() + geom_function(fun=^, args=(2,), xlim=(0, 2), n=3))).args[2] == [0, 1, 4]

    # evenly spaced on the axis
    log_ = only(drawn(ggplot() + geom_function(fun=x -> x, xlim=(1, 100), n=3) + scale_x_log10()))
    @test log_.args[1] ≈ [1, 10, 100]

    both = ggplot() + xlim(-5, 5) + geom_function(@aes(color = "sine"), fun=sin) + geom_function(@aes(color = "cosine"), fun=cos)
    @test plot_will_render(both)
    @test allunique(Makie.to_color(q.kwargs[:color]) for q in drawn(both))
    @test TidierPlots.as_GridLayout(both).content |> length == 2
    @test only(drawn(ggplot() + stat_function(fun=exp, geom="point", n=20))).type == :Scatter
    for q in (p + stat_function(fun=f, args=(mean=45,), geom="area", alpha=0.3), p + geom_function(fun=sin) + facet_wrap(:species),
        p + geom_function(fun=x -> x > 40 ? 0.01 : nothing), p + geom_function(fun=x -> 0.1) + coord_flip())
        @test plot_will_render(q)
    end
    @test_throws "fun" draw_ggplot(ggplot() + geom_function())
end
