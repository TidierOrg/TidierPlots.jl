# functions for programs that make plots, or look at what is in them

"""
    fortify(object; ...)

Turn an object into a `DataFrame`, which is done for the `data` of plots and layers that is not a table. Packages can add methods for their own types.

# Examples

```julia
struct Walk
    steps::Vector{Float64}
end
TidierPlots.fortify(w::Walk) = DataFrame(time = eachindex(w.steps), place = cumsum(w.steps))

ggplot(Walk(randn(100)), @aes(time, place)) + geom_line()
```
"""
fortify(x::AbstractDataFrame; kwargs...) = DataFrame(x; copycols=false)
fortify(x; kwargs...) = is_table(x) ? DataFrame(x; copycols=false) :
                        throw(ArgumentError("Data should be a DataFrame or another table, not a $(typeof(x))"))

# whether there is a method for this type, other than the one for everything
const _fortify_signature = Tuple{typeof(fortify),Any}
can_fortify(x) = which(fortify, Tuple{typeof(x)}).sig != _fortify_signature

"""
    autoplot(object; ...)
    autolayer(object; ...)

A plot of an object, or a layer with it. There are no methods in TidierPlots, except for the plots themselves. They are functions that packages can add methods to:

```julia
struct Walk
    steps::Vector{Float64}
end
TidierPlots.fortify(w::Walk) = DataFrame(time = eachindex(w.steps), place = cumsum(w.steps))
TidierPlots.autoplot(w::Walk) = ggplot(fortify(w), @aes(time, place)) + geom_line()

autoplot(Walk(randn(100)))
```
"""
autoplot(object; kwargs...) = throw(ArgumentError("There is no autoplot for a $(typeof(object)). Add one with TidierPlots.autoplot(x::$(nameof(typeof(object)))) = ..."))
autolayer(object; kwargs...) = throw(ArgumentError("There is no autolayer for a $(typeof(object)). Add one with TidierPlots.autolayer(x::$(nameof(typeof(object)))) = ..."))
autoplot(plot::Union{GGPlot,GGPlotGrid}) = plot
@doc (@doc autoplot) autolayer

"""
    is_ggplot(x)
    is_layer(x), is_mapping(x), is_theme(x), is_facet(x), is_coord(x)

Whether `x` is a plot, a layer such as `geom_point()` (or several of them), the result of `aes`, a theme, facets or coordinates.
"""
is_ggplot(x) = x isa GGPlot
is_layer(x) = x isa Union{Geom,Vector{Geom}}
is_mapping(x) = x isa Aesthetics
is_theme(x) = x isa Union{GGTheme,Attributes} || x isa AxisOptions && haskey(x.opt, :_theme)
is_facet(x) = x isa FacetOptions
is_coord(x) = x isa AxisOptions && haskey(x.opt, :coord)
for f in (:is_layer, :is_mapping, :is_theme, :is_facet, :is_coord)
    @eval @doc (@doc is_ggplot) $f
end

"""
    layer_data(plot = last_plot(), i = 1)
    get_layer_data(plot = last_plot(), i = 1)

The data of layer `i` as it is drawn: after statistics, positions and scales. Colors are the ones on the plot, `PANEL` is the number of the facet, and variables such as `count` are the ones that
[`after_stat`](@ref) can use. Some geoms have more than one layer. For example, `geom_smooth` has a band and a line.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(body_mass_g, fill = species)) + geom_histogram(bins = 5)
layer_data(p)
```
"""
function layer_data(plot::GGPlot=last_plot(), i::Integer=1)
    1 <= i <= length(plot.geoms) || throw(ArgumentError("There is no layer $i. The plot has $(length(plot.geoms))."))
    found = Dict{Int,DataFrame}()
    as_GridLayout(plot; inspect=(layer, data) -> (found[layer] = data))
    return get(found, i, DataFrame())
end
layer_data(i::Integer) = layer_data(last_plot(), i)
const get_layer_data = layer_data

# data with the names of ggplot2, for layer_data
function inspected_data(drawn, raw_aes, special_aes, names_in_order, sideways)
    data = copy(drawn)
    names_ = Dict{Symbol,Symbol}(:markersize => :size, :fontsize => :size, :marker => :shape, :linestyle => :linetype, :strokecolor => :color, :text => :label)
    for k in keys(raw_aes)
        names_[get(special_aes, k, k)] = k
    end
    haskey(names_, :color) || !hasproperty(data, :strokecolor) || (names_[:color] = :fill)
    data.PANEL = hasproperty(data, :facet) ? Int[something(findfirst(==(f), names_in_order), 0) for f in data.facet] : ones(Int, nrow(data))
    select!(data, Not(intersect([:facet, :__width], propertynames(data))))
    new = Dict{Symbol,Symbol}()
    for old in propertynames(data)
        name = get(names_, old, old)
        sideways && (name = get(_swapped_aes, name, name))
        new[old] = name in values(new) ? old : name
    end
    return rename!(data, new)
end

"""
    get_panel_scales(plot = last_plot(), i = 1)

What the axes of panel `i` show: a `NamedTuple` with `x` and `y`, which have the `limits`, `breaks`, `labels` and `scale` (a function such as `log10`). For [`coord_flip`](@ref), `x` is
the horizontal axis. This only works for straight axes.
"""
function get_panel_scales(plot::GGPlot=last_plot(), i::Integer=1)
    axes_ = panel_axis_specs(as_GridLayout(plot))
    1 <= i <= length(axes_) || throw(ArgumentError("There is no panel $i. The plot has $(length(axes_))."))
    haskey(plot.axis_options.opt, :coord) && plot.axis_options.opt[:coord].kind != :cartesian &&
        throw(ArgumentError("get_panel_scales only works for straight axes."))
    # Makie knows best what an axis shows
    figure = Makie.plot(Makie.SpecApi.GridLayout(axes_[i])).figure
    Makie.update_state_before_display!(figure)
    axis = only(a for a in figure.content if a isa Makie.Axis)
    shown = axis.finallimits[]
    function side(k, ticks, scale, reversed)
        limits = Float64.((minimum(shown)[k], maximum(shown)[k]))
        values, labels = Makie.get_ticks(ticks, scale, k == 1 ? axis.xtickformat[] : axis.ytickformat[], limits...)
        keep = [n for n in eachindex(values) if limits[1] <= values[n] <= limits[2]]
        return (; limits=reversed ? reverse(limits) : limits, breaks=collect(values)[keep], labels=collect(labels)[keep], scale)
    end
    return (; x=side(1, axis.xticks[], axis.xscale[], axis.xreversed[]), y=side(2, axis.yticks[], axis.yscale[], axis.yreversed[]))
end

panel_axis_specs(x) = x isa Makie.BlockSpec ? (x.type == :Axis ? [x] : Makie.BlockSpec[]) :
                      reduce(vcat, [panel_axis_specs(c[2]) for c in x.content]; init=Makie.BlockSpec[])

"""
    qplot(x, y = nothing; data = nothing, geom = "auto", xlim, ylim, log = "", main, xlab, ylab, asp, ...)

A quick way to make common plots. `x`, `y` and other aesthetics are names of columns of `data`, or vectors if there is no `data`. The `geom` can be a name or a vector of names. By default it is
"point" with `x` and `y`, "bar" for categories, and "histogram" for numbers. `log` is "x", "y" or "xy". A value that is neither a `Symbol` nor a vector is a constant, such as `size = 20`.

[`ggplot`](@ref) can do more, and is better for everything that is more than a quick look.

# Examples

```julia
mpg = mpg_data();
qplot(:displ, :hwy; data = mpg, colour = :drv)
qplot(:hwy; data = mpg, geom = ["histogram"], bins = 10)
qplot(1:10, (1:10) .^ 2; geom = ["point", "line"], main = "Squares")
```
"""
function qplot(x, y=nothing; data=nothing, geom="auto", xlim=nothing, ylim=nothing, log="", main=nothing, xlab=nothing, ylab=nothing, asp=nothing, kwargs...)
    table = isnothing(data) ? DataFrame() : copy(to_dataframe(data); copycols=false)
    mapping, constants = Dict{Symbol,Symbol}(), Dict{Symbol,Any}()
    titles = Dict{Symbol,Any}()
    for (k, v) in [(:x, x), (:y, y), collect(pairs(kwargs))...]
        if isnothing(v)
        elseif v isa Symbol && hasproperty(table, v)
            mapping[k] = v
        elseif v isa Symbol && k in (:x, :y)
            throw(ArgumentError("There is no column $v in the data."))
        elseif v isa AbstractVector && !(k in (:bins, :breaks, :quantiles, :draw_quantiles))
            nrow(table) == 0 || length(v) == nrow(table) || throw(ArgumentError("$k has $(length(v)) values, but there are $(nrow(table)) rows."))
            table[!, k] = collect(v)
            mapping[k] = k
        else
            constants[k] = v
        end
    end
    if geom == "auto"
        geom = haskey(mapping, :y) || !haskey(mapping, :x) ? "point" : _is_discrete(table[!, mapping[:x]]) ? "bar" : "histogram"
    end
    p = ggplot(table, Aesthetics(Pair[], Dict{Symbol,Pair}(k => v => identity for (k, v) in mapping)))
    for g in (geom isa AbstractVector ? geom : [geom])
        p += geom_by_name(g)(; constants...)
    end
    all(in("xy"), string(log)) || throw(ArgumentError("log should be \"\", \"x\", \"y\" or \"xy\", not \"$log\""))
    'x' in string(log) && (p += scale_x_log10())
    'y' in string(log) && (p += scale_y_log10())
    given = Dict{Symbol,Any}(k => v for (k, v) in (:x => xlab, :y => ylab, :title => main) if !isnothing(v))
    isempty(given) || (p += labs(; given...))
    isnothing(xlim) && isnothing(ylim) || (p += lims(; (k => v for (k, v) in (:x => xlim, :y => ylim) if !isnothing(v))...))
    isnothing(asp) || (p += theme(aspect_ratio=asp))
    return p
end

# issue 260
@testitem "programming with plots" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    df = DataFrame(x=1:4, y=[1, 3, 2, 4], g=["a", "a", "b", "b"])
    p = ggplot(df, @aes(x, y, color = g)) + geom_point()

    # other data
    small = p + df[1:1, :]
    @test nrow(small.data) == 1 && nrow(p.data) == 4
    @test nrow((p + df[1:2, :] + geom_line()).data) == 2

    # what is drawn
    d = layer_data(p)
    @test d.x == df.x && d.y == df.y && d.PANEL == ones(4)
    @test d.color[1] == d.color[2] != d.color[3]
    @test layer_data(p + facet_wrap(:g)).PANEL == [1, 1, 2, 2]
    @test layer_data(ggplot(df, @aes(g)) + geom_bar()).count == [2, 2]
    @test hasproperty(layer_data(ggplot(df, @aes(g, fill = g)) + geom_bar()), :fill)
    @test layer_data(ggplot(df, @aes(y = g)) + geom_bar()).x == [2, 2]
    @test get_layer_data(p + geom_line(@aes(y = y * 2)), 2).y == 2 .* df.y
    @test_throws ArgumentError layer_data(p, 2)
    s = get_panel_scales(p + scale_x_continuous(breaks=[1, 3], limits=(0, 5)) + scale_y_log10())
    @test s.x.limits == (0, 5) && s.x.breaks == [1, 3] && s.x.labels == ["1", "3"]
    @test s.y.scale == log10
    @test get_panel_scales(ggplot(df, @aes(g, y)) + geom_point()).x.labels == ["a", "b"]
    @test get_panel_scales(p + facet_wrap(:g, scales="free"), 2).x.limits[1] > 2
    @test_throws ArgumentError get_panel_scales(p + coord_polar())

    # types
    @test is_ggplot(p) && !is_ggplot(df)
    @test is_layer(geom_point()) && is_layer(geom_smooth()) && !is_layer(p)
    @test is_mapping(aes(x=:x)) && is_facet(facet_wrap(:g)) && is_coord(coord_flip()) && !is_coord(theme())
    @test is_theme(theme_bw()) && is_theme(theme_minimal()) && is_theme(theme(axis_text=element_blank())) && !is_theme(labs(x=""))

    # other types of data
    struct Walk
        steps::Vector{Float64}
    end
    TidierPlots.fortify(w::Walk) = DataFrame(time=eachindex(w.steps), place=cumsum(w.steps))
    TidierPlots.autoplot(w::Walk) = ggplot(fortify(w), @aes(time, place)) + geom_line()
    walk = Walk([1, 2, 3])
    @test ggplot(walk, @aes(time, place)).data.place == [1, 3, 6]
    @test only(axis(ggplot(@aes(time, place)) + geom_line(data=walk)).plots).args[2] == [1, 3, 6]
    @test only(axis(autoplot(walk)).plots).args[2] == [1, 3, 6]
    @test_throws "no autoplot" autoplot(1)
    @test_throws "no autolayer" autolayer(1)
    @test_throws ArgumentError fortify(1)
    @test autoplot(p) === p

    # qplot
    @test plot_images_equal(qplot(:x, :y; data=df, colour=:g), p + labs(color="g"))
    @test [q.type for q in axis(qplot(1:3, [1, 3, 2]; geom=["point", "line"], main="Title")).plots] == [:Scatter, :Lines]
    @test layer_data(qplot(:g; data=df)).count == [2, 2]
    @test sum(layer_data(qplot(df.x; bins=2)).count) == 4
    @test axis(qplot(:x, :y; data=df, log="x", size=20, xlim=(1, 10), asp=1)).kwargs[:xscale] == log10
    @test_throws ArgumentError qplot(:nope; data=df)
end
