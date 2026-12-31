# aesthetics as they are called in ggplot2, and where their scales are kept
const _scale_names = Dict(:color => :color, :colour => :color, :fill => :fill, :shape => :marker, :linetype => :linestyle,
    :size => :markersize, :linewidth => :linewidth, :alpha => :alpha)

function scale_name(a)
    haskey(_scale_names, Symbol(a)) || throw(ArgumentError("There is no scale for $a. Use x, y, $(join(sort(collect(keys(_scale_names))), ", "))"))
    return _scale_names[Symbol(a)]
end

_is_category(x) = x isa Union{AbstractString,Symbol,AbstractChar,CategoricalValue}

"""
Internal function. The options for the limits of an axis. Limits from high to low reverse the axis.
"""
function limit_options(axis, limits)
    isnothing(limits) && return Dict{Symbol,Any}(Symbol(axis, :_limits) => nothing)
    limits = collect(Any, limits)
    any(_is_category, limits) && return Dict{Symbol,Any}(Symbol(axis, :_discrete) => Dict{Symbol,Any}(:limits => limits))
    length(limits) == 2 || throw(ArgumentError("The limits of a continuous axis are two values, not $(length(limits))."))
    a, b = limits
    reversed = !isnothing(a) && !isnothing(b) && date_number(a) > date_number(b)
    opt = Dict{Symbol,Any}(Symbol(axis, :_limits) => reversed ? (b, a) : (a, b))
    reversed && (opt[Symbol(axis, :reversed)] = true)
    return opt
end

"""
    lims(; x, y, color, fill, shape, linetype, size, linewidth, alpha)
    lims(plot::GGPlot; ...)
    xlim(from, to)
    ylim(from, to)

Set the limits of scales.

For numbers and dates, limits are two values, and `nothing` leaves one end to the data. If the first one is larger, the
axis is reversed. For categories, limits are all categories that are shown, in order.

Limits of an axis zoom in, like [`coord_cartesian`](@ref). ggplot2 removes the data outside of them before anything is
calculated, which `scale_x_continuous(limits = ..., oob = "censor")` does.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point()
p + lims(x = (40, 50), y = (nothing, 20))
p + xlim(50, 40)
p + lims(color = ["Gentoo", "Adelie"])
```
"""
function lims(; kwargs...)
    opt, legend = Dict{Symbol,Any}(), Dict()
    for (a, limits) in kwargs
        if a in (:x, :y)
            merge!(opt, limit_options(a, limits))
        else
            legend[scale_name(a)] = Dict{Symbol,Any}(:limits => limits)
        end
    end
    return AxisOptions(opt, Dict(), legend)
end

lims(plot::GGPlot; kwargs...) = plot + lims(; kwargs...)

xlim(limits...) = lims(x=length(limits) == 1 ? only(limits) : limits)
ylim(limits...) = lims(y=length(limits) == 1 ? only(limits) : limits)
xlim(plot::GGPlot, limits...) = plot + xlim(limits...)
ylim(plot::GGPlot, limits...) = plot + ylim(limits...)

@doc (@doc lims) xlim
@doc (@doc lims) ylim

"""
    expand_limits(; x, y, color, fill, size, ...)

Make sure that scales include some values, which can be one value or several.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = body_mass_g)) + geom_point() + expand_limits(y = 0)
```
"""
function expand_limits(; kwargs...)
    as_vector(v) = v isa Union{Tuple,AbstractVector} ? collect(Any, v) : Any[v]
    opt, legend = Dict{Symbol,Any}(), Dict()
    for (a, values) in kwargs
        if a in (:x, :y)
            opt[Symbol(a, :_include)] = as_vector(values)
        else
            legend[scale_name(a)] = Dict{Symbol,Any}(:include => as_vector(values))
        end
    end
    return AxisOptions(opt, Dict(), legend)
end

expand_limits(plot::GGPlot; kwargs...) = plot + expand_limits(; kwargs...)

struct Expansion
    mult::Tuple{Float64,Float64}
    add::Tuple{Float64,Float64}
end

"""
    expansion(; mult = 0, add = 0)

The space between the data and the ends of an axis, for the `expand` argument of scales such as
[`scale_y_continuous`](@ref scale_x_continuous). `mult` is a fraction of the length of the axis, and `add` is in the units of the data (or
categories). Both are one number, or two numbers for the lower and the upper end.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = species)) + geom_bar() + scale_y_continuous(expand = expansion(mult = (0, 0.1)))
```
"""
function expansion(; mult=0, add=0)
    both(v) = v isa Real ? (Float64(v), Float64(v)) : (Float64(v[1]), Float64(v[2]))
    return Expansion(both(mult), both(add))
end

# limits for an axis with an `add` expansion, which Makie does not have
function expanded_limits(e::Expansion, limit, data)
    isempty(data) && return limit
    a, b = something(limit, (nothing, nothing))
    lo, hi = extrema(data)
    return (something(a, lo - e.mult[1] * (hi - lo) - e.add[1]), something(b, hi + e.mult[2] * (hi - lo) + e.add[2]))
end

# issue 243
@testitem "limits" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    function shown(p)
        Makie.update_state_before_display!(draw_ggplot(p))
        l = first(a for a in draw_ggplot(p).figure.content if a isa Makie.Axis).finallimits[]
        return (minimum(l)[1], maximum(l)[1]), (minimum(l)[2], maximum(l)[2])
    end
    df = DataFrame(x=1.0:5, y=[2.0, 3, 5, 6, 10], g=["a", "b", "c", "a", "b"])
    p = ggplot(df, @aes(x, y, color = g)) + geom_point()

    @test plot_images_equal(p + xlim(2, 4) + ylim(0, 8), p + lims(x=(2, 4), y=(0, 8)))
    @test plot_images_equal(xlim(p, 2, 4), p + lims(x=(2, 4)))
    # from high to low
    @test axis(p + xlim(4, 2)).kwargs[:xreversed]
    @test plot_images_equal(p + xlim(4, 2), p + scale_x_reverse(limits=(2, 4)))
    @test plot_images_equal(p + scale_x_continuous(limits=(4, 2)), p + scale_x_reverse(limits=(2, 4)))

    # categories
    q = ggplot(df, @aes(g, y)) + geom_point()
    @test axis(q + xlim("c", "a")).kwargs[:xticks][2] == ["c", "a"]
    @test axis(q + lims(x=["c", "a"]) + scale_x_discrete(labels=uppercase ∘ string)).kwargs[:xticks][2] isa Vector

    # other scales
    colors(p) = RGB.(axis(p).plots[1].kwargs[:color])
    @test colors(p + lims(color=["b", "a"]))[1:3] ≈ [TidierPlots._default_discrete_colors[2:-1:1]; RGB(0.5, 0.5, 0.5)]
    @test colors(p + scale_color_manual(values=["red", "blue"]) + lims(colour=["b", "a"]))[1:2] == [RGB(0, 0, 1), RGB(1, 0, 0)]
    s = ggplot(df, @aes(x, y, size = x)) + geom_point()
    @test axis(s + lims(size=(1, 9)) + scale_radius(range=(0, 8))).plots[1].kwargs[:markersize] == 0:4
    @test_throws ArgumentError lims(nope=1)

    # values to include
    @test shown(p + expand_limits(y=0))[2][1] <= 0
    @test shown(p + expand_limits(y=0))[1] == shown(p)[1]
    @test shown(p + coord_flip() + expand_limits(y=[0, 20]))[1][2] >= 20
    @test axis(q + expand_limits(x="z")).kwargs[:xticks][2] == ["a", "b", "c", "z"]
    @test axis(s + scale_radius(range=(0, 8)) + expand_limits(size=9)).plots[1].kwargs[:markersize] == 0:4

    # space around the data
    @test all(shown(p + scale_x_continuous(expand=expansion(mult=(0, 0.25))))[1] .≈ (1, 6))
    @test all(shown(p + scale_x_continuous(expand=expansion(add=(1, 2))))[1] .≈ (0, 7))
    @test all(shown(p + scale_x_continuous(expand=(0.25, 0)))[1] .≈ (0, 5))
    bars = ggplot(df, @aes(g)) + geom_bar() + scale_y_continuous(expand=expansion(mult=(0, 0.1)))
    @test shown(bars)[2][1] == 0
end
