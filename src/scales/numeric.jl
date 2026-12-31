# transformations that can be chosen by the names that ggplot2 uses
const _transformations = Dict{String,Function}(
    "identity" => identity, "log10" => Makie.log10, "log2" => Makie.log2, "log" => Makie.log,
    "sqrt" => Makie.sqrt, "logit" => Makie.logit, "pseudo_log" => Makie.pseudolog10,
    "pseudolog10" => Makie.pseudolog10, "symlog10" => Makie.Symlog10(1.0))

to_transformation(f) = f === Makie.Symlog10 ? _transformations["symlog10"] : f
to_transformation(f::Symbol) = to_transformation(string(f))
to_transformation(f::AbstractString) = get(_transformations, f) do
    throw(ArgumentError("There is no transformation called \"$f\". Use a function, \"reverse\", or one of " *
                        join(repr.(sort(collect(keys(_transformations)))), ", ")))
end

"""
Internal function. An error for arguments that a scale does not have, so that they are not ignored.
"""
function check_scale_args(name, given, known)
    unknown = sort(setdiff(Symbol.(given), known))
    isempty(unknown) || throw(ArgumentError(
        "$name does not have the argument$(length(unknown) == 1 ? "" : "s") $(join(unknown, ", ")). It has $(join(sort(known), ", ")).",
    ))
end

const _position_scale_options = [:name, :breaks, :n_breaks, :minor_breaks, :labels, :limits, :expand, :oob,
    :trans, :transform, :reversed, :position, :guide]

# ticks that are chosen by a function of the two ends of the axis
struct BreaksFunction
    f::Any
end

Makie.get_tickvalues(b::BreaksFunction, _, vmin, vmax) = Float64[x for x in b.f([vmin, vmax]) if vmin <= x <= vmax]
Makie.get_minor_tickvalues(b::BreaksFunction, _, _, vmin, vmax) = Float64[x for x in b.f([vmin, vmax]) if vmin <= x <= vmax]

const _out_of_bounds = (:keep, :censor, :squish)

function continuous_scale_to_ggoptions(args_dict::Dict)
    scale = args_dict["scale"]
    opt = Dict{Symbol,Any}()
    set(name, value) = (opt[Symbol(scale, name)] = value)
    given(name) = haskey(args_dict, name)

    given("name") && set("label", something(args_dict["name"], ""))

    trans = get(args_dict, "transform", get(args_dict, "trans", nothing))
    reversed = get(args_dict, "reversed", nothing)
    if trans isa Union{AbstractString,Symbol} && string(trans) == "reverse"
        trans, reversed = nothing, true
    end
    isnothing(trans) || set("scale", to_transformation(trans))
    isnothing(reversed) || set("reversed", reversed)

    if given("breaks")
        breaks = args_dict["breaks"]
        if isnothing(breaks)
            foreach(k -> set(k, false), ("ticksvisible", "ticklabelsvisible", "gridvisible"))
        else
            set("ticks", breaks isa Function ? BreaksFunction(breaks) : breaks)
        end
    elseif given("n_breaks")
        set("ticks", Makie.WilkinsonTicks(args_dict["n_breaks"]))
    end

    if given("labels")
        labels = args_dict["labels"]
        if isnothing(labels)
            set("ticklabelsvisible", false)
        elseif labels isa AbstractVector
            breaks = get(args_dict, "breaks", nothing)
            breaks isa AbstractVector && length(breaks) == length(labels) ||
                throw(ArgumentError("A vector of `labels` needs a vector of `breaks` with the same length."))
            set("ticks", (breaks, string.(labels)))
        else
            set("tickformat", labels)
        end
    end

    if given("minor_breaks")
        minor = args_dict["minor_breaks"]
        set("minorgridvisible", !isnothing(minor))
        isnothing(minor) || set("minorticks", minor isa Function ? BreaksFunction(minor) :
                                              minor isa Integer ? Makie.IntervalsBetween(minor) : minor)
    end

    given("limits") && merge!(opt, limit_options(Symbol(scale), args_dict["limits"]))
    if given("oob")
        oob = Symbol(args_dict["oob"])
        oob in _out_of_bounds || throw(ArgumentError("oob should be \"keep\", \"censor\" or \"squish\", not \"$oob\""))
        set("_oob", oob)
    end

    if given("expand")
        e = args_dict["expand"]
        e isa Expansion || (e = expansion(mult=e))
        e.add == (0, 0) ? set("autolimitmargin", e.mult) : set("_expand", e)
    end

    given("position") && set("axisposition", Symbol(args_dict["position"]))

    given("guide") && merge!(opt, axis_guide_options(Symbol(scale), args_dict["guide"]))

    given("binned") && set("_binned", args_dict["binned"])

    return AxisOptions(opt, Dict(), Dict())
end

# Generator - generates two function signatures

function scale_template(scale, f; trans=nothing, reverse=nothing, known=_position_scale_options)
    function options(name; kwargs...)
        length(name) > 1 && throw(ArgumentError("Only the name of a scale can be given without a keyword."))
        args_dict = Dict{String,Any}(string(k) => v for (k, v) in kwargs)
        check_scale_args("The scale", keys(args_dict), known)
        isempty(name) || (args_dict["name"] = only(name))
        args_dict["scale"] = scale
        isnothing(trans) || haskey(args_dict, "transform") || get!(args_dict, "trans", trans)
        isnothing(reverse) || get!(args_dict, "reversed", reverse)
        return f(args_dict)
    end
    scale_function(name...; kwargs...) = options(name; kwargs...)
    scale_function(plot::GGPlot, name...; kwargs...) = plot + options(name; kwargs...)
    return scale_function
end

function binned_scale_to_ggoptions(args_dict::Dict)
    breaks, n = pop!(args_dict, "breaks", nothing), pop!(args_dict, "n_breaks", 10)
    args_dict["binned"] = something(breaks, n)
    return continuous_scale_to_ggoptions(args_dict)
end

"""
Internal function. Applies the position scales that change the data, before anything is calculated from
it: `oob` for values outside of the limits, and the bins of `scale_x_binned`. `edges` holds the bins of
each axis.
"""
function scale_positions!(aes_dict, plot_data, opt, edges)
    for axis in (:x, :y)
        limits, oob = get(opt, Symbol(axis, :_limits), nothing), get(opt, Symbol(axis, :_oob), :keep)
        clip = oob != :keep && !isnothing(limits)
        clip || haskey(edges, axis) || continue
        positions = own_aes(aes_dict, plot_data, axis == :x ? _x_positions : _y_positions)
        keep = trues(nrow(plot_data))
        columns = Dict{Symbol,Any}()
        for k in positions
            v = evaluate_aes(aes_dict[k], plot_data)
            _is_discrete(v) && continue
            if clip
                lo, hi = something(limits[1], -Inf), something(limits[2], Inf)
                below(x) = !ismissing(x) && date_number(x) < date_number(lo)
                above(x) = !ismissing(x) && date_number(x) > date_number(hi)
                if oob == :squish
                    v = [below(x) ? lo : above(x) ? hi : x for x in v]
                else
                    keep .&= .!(below.(v) .| above.(v))
                end
            end
            haskey(edges, axis) && !_is_date(v) && (v = bin_centers(v, edges[axis]))
            columns[k] = v
        end
        plot_data = copy(plot_data)
        for (k, v) in columns
            name = Symbol("__scaled_", k)
            plot_data[!, name] = v
            aes_dict[k] = name => identity
        end
        plot_data = plot_data[keep, :]
    end
    return plot_data
end

function bin_centers(v, edges)
    return map(v) do x
        ismissing(x) && return missing
        i = clamp(searchsortedfirst(edges, x) - 1, 1, length(edges) - 1)
        (edges[i] + edges[i+1]) / 2
    end
end

"""
Internal function. The bins of a binned axis: the breaks, and the ends of the data or the limits.
"""
function binned_edges(plot::GGPlot, opt, axis)
    haskey(opt, Symbol(axis, :_binned)) || return nothing
    breaks, limits = opt[Symbol(axis, :_binned)], get(opt, Symbol(axis, :_limits), nothing)
    values = Float64[]
    for geom in plot.geoms
        data, mappings = position_mappings(plot, geom, axis)
        for m in mappings
            v = evaluate_aes(m, data)
            nonmissingtype(eltype(v)) <: Real || throw(ArgumentError("scale_$(axis)_binned needs numbers."))
            append!(values, filter(isfinite, collect(skipmissing(v))))
        end
    end
    isempty(values) && return nothing
    lo, hi = extrema(values)
    isnothing(limits) || ((lo, hi) = (something(limits[1], lo), something(limits[2], hi)))
    lo == hi && ((lo, hi) = (lo - 0.5, hi + 0.5))
    inner = breaks isa Integer ? round_breaks(lo, hi, breaks) : Float64.(breaks)
    return unique(vcat(lo, sort(filter(b -> lo < b < hi, inner)), hi))
end

# Definitions

"""
    scale_x_binned(name; n_breaks = 10, breaks, labels, limits, ...)
    scale_y_binned(name; ...)

Divide the numbers on an axis into bins, with ticks between them. Values are drawn in the middle of their bin.

# Arguments

- `n_breaks`: the approximate number of bins
- `breaks`: a vector with the borders between bins
- the other arguments are those of [`scale_x_continuous`](@ref)

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(body_mass_g)) + geom_bar() + scale_x_binned()
```
"""
scale_x_binned = scale_template("x", binned_scale_to_ggoptions; known=setdiff(_position_scale_options, [:minor_breaks]))
scale_y_binned = scale_template("y", binned_scale_to_ggoptions; known=setdiff(_position_scale_options, [:minor_breaks]))
"""
    scale_x_continuous(name; breaks, n_breaks, labels, minor_breaks, limits, transform, ...)
    scale_x_log10(...), scale_x_sqrt(...), scale_x_reverse(...)
    scale_x_log2(...), scale_x_log(...), scale_x_logit(...), scale_x_pseudolog10(...), scale_x_symlog10(...)

Change an axis with numbers. All of these have a version for the y axis, such as `scale_y_continuous`. The ones with other names have a transformation, and are otherwise the same.

# Arguments

- `name`: the title of the axis, `nothing` for none. Can be the first argument, without its name
- `breaks`: a vector with the places of ticks, a function of the two ends of the axis, or `nothing` for no ticks
- `n_breaks`: the approximate number of ticks
- `labels`: text for each of the `breaks`, a function such as [`label_number`](@ref), or `nothing` for no labels
- `minor_breaks`: places of the lines between the ticks, a function, how many parts there are between ticks, or `nothing`
- `limits`: the two ends of the axis. One of them can be `nothing`. This zooms in, unless `oob` says something else
- `oob`: what happens to values outside of the limits: `"keep"` (default), `"censor"` to remove them before anything is calculated, or `"squish"` to move them to the limits
- `expand`: space between the data and the ends of the axis, see [`expansion`](@ref)
- `transform` (or `trans`): a function such as `log10`, or a name such as `"log10"`, `"sqrt"` or `"reverse"`
- `reversed`: `true` for an axis that goes the other way
- `position`: `"bottom"` or `"top"`, and `"left"` or `"right"` for the y axis
- `guide`: `"none"` or [`guide_axis`](@ref)

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point();

p + scale_x_continuous("Mass (g)", breaks = [3000, 4500, 6000])
p + scale_x_continuous(labels = label_number(suffix = " g"), limits = (0, nothing))
p + scale_x_log10() + scale_y_reverse()
```
"""
scale_x_continuous = scale_template("x", continuous_scale_to_ggoptions)
scale_y_continuous = scale_template("y", continuous_scale_to_ggoptions)
scale_x_log10 = scale_template("x", continuous_scale_to_ggoptions; trans=Makie.log10)
scale_y_log10 = scale_template("y", continuous_scale_to_ggoptions; trans=Makie.log10)
scale_x_reverse = scale_template("x", continuous_scale_to_ggoptions; reverse=true)
scale_y_reverse = scale_template("y", continuous_scale_to_ggoptions; reverse=true)
scale_x_sqrt = scale_template("x", continuous_scale_to_ggoptions; trans=Makie.sqrt)
scale_y_sqrt = scale_template("y", continuous_scale_to_ggoptions; trans=Makie.sqrt)
scale_x_log2 = scale_template("x", continuous_scale_to_ggoptions; trans=Makie.log2)
scale_y_log2 = scale_template("y", continuous_scale_to_ggoptions; trans=Makie.log2)
scale_x_log = scale_template("x", continuous_scale_to_ggoptions; trans=Makie.log)
scale_y_log = scale_template("y", continuous_scale_to_ggoptions; trans=Makie.log)
scale_x_logit = scale_template("x", continuous_scale_to_ggoptions; trans=Makie.logit)
scale_y_logit = scale_template("y", continuous_scale_to_ggoptions; trans=Makie.logit)
scale_x_pseudolog10 = scale_template("x", continuous_scale_to_ggoptions; trans=Makie.pseudolog10)
scale_y_pseudolog10 = scale_template("y", continuous_scale_to_ggoptions; trans=Makie.pseudolog10)
scale_x_symlog10 = scale_template("x", continuous_scale_to_ggoptions; trans=Makie.Symlog10)
scale_y_symlog10 = scale_template("y", continuous_scale_to_ggoptions; trans=Makie.Symlog10)

@testitem "scale_x/y_continuous" setup = [TidierPlotsSetup] begin
    t = ggplot(penguins, @aes(x = body_mass_g, y = bill_length_mm)) +
        geom_point() +
        scale_x_continuous(
            name="Mass (g)",
            trans=log10
        ) +
        scale_y_continuous(
            name="Length",
            reversed=true,
            labels=label_number(; suffix="mm")
        )

    m = Makie.plot(
        Makie.SpecApi.GridLayout([
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.body_mass_g,
                        penguins.bill_length_mm;
                    )],
                xlabel="Mass (g)",
                xscale=log10,
                ylabel="Length",
                yreversed=true,
                ytickformat=label_number(; suffix="mm")),
        ])
    )

    @test plot_images_equal(t, m)

    scale = TidierPlots.continuous_scale_to_ggoptions(
        Dict("scale" => "x", "trans" => log, "reversed" => true)
    )
    @test scale.opt[:xreversed] == true
    @test scale.opt[:xscale] == log

    scale = scale_x_reverse()

    @test scale.opt[:xreversed] == true

    t = ggplot(DataFrame(x=[1, 2], y=[2, 3], shape=["a", "b"])) +
        geom_point(aes(x=:x, y=:y, shape=:shape)) + scale_shape()

    m = Makie.plot(
        Makie.SpecApi.GridLayout([
            (1, 1) => Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        [1, 2],
                        [2, 3]; marker=[:circle, :cross]
                    )]
            ), (1, 2) => Makie.SpecApi.Legend(
                [MarkerElement(marker=:circle, markersize=12),
                    MarkerElement(marker=:cross, markersize=12)],
                ["a", "b"], "shape"
            )
        ])
    )

    @test plot_images_equal(t, m)

    t = ggplot(DataFrame(x=[1, 2], y=[2, 3])) +
        geom_point(aes(x=:x, y=:y, size=:y)) + scale_size(range=[5, 10])

    m = Makie.plot(
        Makie.SpecApi.GridLayout([
            (1, 1) => Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        [1, 2],
                        [2, 3]; markersize=[5, 10]
                    )]
            ), (1, 2) => Makie.SpecApi.Legend(
                [MarkerElement(marker=:circle, markersize=5),
                    MarkerElement(marker=:circle, markersize=10)],
                ["2", "3"], "y"
            )
        ])
    )

    @test plot_images_equal(t, m)

    t = ggplot(DataFrame(x=[1, 2, 1, 2],
        y=[2, 3, 1, 4],
        l=[1, 1, 2, 2])) +
        geom_line(aes(x=:x, y=:y, group=:l, linewidth=:l))

    m = Makie.plot(
        Makie.SpecApi.GridLayout([
            (1, 1) => Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Lines,
                        [1, 2],
                        [2, 3];
                        color=RGBA(0.0, 0.4470588235294118, 0.6980392156862745, 1.0)
                    ),
                    Makie.PlotSpec(
                        :Lines,
                        [1, 2],
                        [1, 4];
                        color=RGBA(0.0, 0.4470588235294118, 0.6980392156862745, 1.0), linewidth=2
                    )]
            )
        ])
    )

    t = ggplot(DataFrame(x=[1, 2, 1, 2],
        y=[2, 3, 1, 4],
        l=[1, 1, 2, 2])) +
        geom_line(aes(x=:x, y=:y, group=:l, alpha=:l)) + scale_alpha() + guides(alpha="none")

    m = Makie.plot(
        Makie.SpecApi.GridLayout([
            (1, 1) => Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Lines,
                        [1, 2],
                        [2, 3];
                        color=RGBA(0.0, 0.4470588235294118, 0.6980392156862745, 1.0)
                    ),
                    Makie.PlotSpec(
                        :Lines,
                        [1, 2],
                        [1, 4];
                        color=RGBA(0.0, 0.4470588235294118, 0.6980392156862745, 1.0)
                    )]
            )
        ])
    )

    @test plot_images_equal(t, m)
end

@testitem "scale breaks, limits and position" setup=[TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point()
    s = scale_y_continuous(breaks=[15, 20], limits=(10, 25), expand=0, position="right")
    @test s.opt[:yticks] == [15, 20]
    @test s.opt[:yautolimitmargin] == (0, 0)
    @test s.opt[:yaxisposition] == :right
    @test plot_will_render(p + s)
    @test plot_images_equal(p + scale_x_continuous(limits=(30, 60)), p + lims(x=(30, 60)))
    @test plot_images_equal(p + scale_x_continuous(limits=(30, 60)) + scale_y_continuous(limits=(10, 25)),
        p + lims(x=(30, 60), y=(10, 25)))
    @test plot_will_render(p + scale_x_continuous(n_breaks=10))
end

# issue 249
@testitem "missing values in scales" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = only(find_axis(TidierPlots.as_GridLayout(p)).plots)
    colors(p) = RGB.(drawn(p).kwargs[:color])
    legend_labels(p) = [e.label[] for e in only(TidierPlots.as_GridLayout(p).content[2][2].content[1][2].kwargs[:entrygroups])[2]]
    grey, red = RGB(0.5, 0.5, 0.5), RGB(1, 0, 0)

    df = DataFrame(x=1:3, y=1:3, z=[1, missing, 3], g=["a", missing, "b"], w=[1.0, NaN, 3.0])
    p = ggplot(df, @aes(x, y))
    for (points, na) in ((geom_point(@aes(color = z)), scale_color_viridis_c(na_value="red")),
        (geom_point(@aes(color = w)), scale_color_continuous(na_value="red")),
        (geom_point(@aes(color = z)), scale_color_binned(na_value="red")),
        (geom_point(@aes(color = g)), scale_color_discrete(na_value="red")),
        (geom_point(@aes(fill = g)), scale_fill_manual(values=["blue", "green"], na_value=:red)))
        @test colors(p + points)[2] ≈ grey atol = 0.01
        @test colors(p + points + na)[2] == red
        @test plot_will_render(p + points)
    end

    # the key of missing values comes last, and can be left out together with the values
    @test legend_labels(p + geom_point(@aes(color = g))) == ["a", "b", "NA"]
    without = p + geom_point(@aes(color = g)) + scale_color_discrete(na_translate=false)
    @test legend_labels(without) == ["a", "b"]
    @test drawn(without).args[1] == [1, 3]

    # there is no shape for a missing value, unless one is chosen
    shapes = p + geom_point(@aes(shape = g))
    @test drawn(shapes).args[1] == [1, 3]
    @test drawn(shapes + scale_shape(na_value="cross")).kwargs[:marker][2] == TidierPlots._shape_numbers[4]
end

# issue 244
@testitem "arguments of scales" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point()

    # nothing is ignored
    @test_throws "does not have the argument foo" scale_x_continuous(foo=1)
    @test_throws "does not have the arguments bar, foo" scale_y_log10(foo=1, bar=2)
    @test_throws ArgumentError scale_x_continuous("a", "b")
    @test_throws ArgumentError scale_color_viridis_c(foo=1)
    @test_throws ArgumentError scale_fill_manual(values=["red"], foo=1)
    @test_throws ArgumentError scale_size(foo=1)

    # the name comes first
    @test scale_x_continuous("Length").opt[:xlabel] == "Length"
    @test scale_x_continuous(p, "Length").axis_options.opt[:xlabel] == "Length"
    @test scale_x_continuous(name=nothing).opt[:xlabel] == ""
    @test scale_color_brewer("Kind", palette="Set1").legend_options[:color][:name] == "Kind"
    @test scale_fill_viridis_c("Kind").legend_options[:fill][:name] == "Kind"
    @test scale_color_manual("Kind", values=["red"]).legend_options[:color][:name] == "Kind"
    @test !haskey(scale_color_manual("red", "white").legend_options[:color], :name)
    @test scale_color_continuous("Kind").legend_options[:color][:name] == "Kind"
    @test !haskey(scale_color_continuous("julia").legend_options[:color], :name)
    @test scale_size("Kind").legend_options[:markersize][:name] == "Kind"
    @test scale_shape("Kind").legend_options[:marker][:name] == "Kind"

    # transformations
    @test scale_x_continuous(transform="log10").opt[:xscale] == log10
    @test scale_x_continuous(trans="sqrt").opt[:xscale] == sqrt
    @test scale_x_continuous(transform="reverse").opt[:xreversed]
    @test_throws "no transformation" scale_x_continuous(transform="nope")
    @test plot_will_render(p + scale_x_symlog10())

    # labels and breaks
    @test scale_x_continuous(breaks=[40, 50], labels=["a", "b"]).opt[:xticks] == ([40, 50], ["a", "b"])
    @test_throws ArgumentError scale_x_continuous(labels=["a", "b"])
    @test_throws ArgumentError scale_x_continuous(breaks=[1], labels=["a", "b"])
    @test plot_images_equal(p + scale_x_continuous(breaks=l -> 40:10:50), p + scale_x_continuous(breaks=[40, 50]))
    @test !scale_x_continuous(labels=nothing).opt[:xticklabelsvisible]
    @test !scale_x_continuous(breaks=nothing).opt[:xgridvisible]
    @test !scale_x_continuous(guide="none").opt[:xticksvisible]
    m = axis(p + scale_x_continuous(minor_breaks=[42.5, 47.5])).kwargs
    @test m[:xminorgridvisible] && m[:xminorticks] == [42.5, 47.5]
    @test plot_will_render(p + scale_x_continuous(minor_breaks=5) + scale_y_continuous(minor_breaks=l -> l[1]:l[2]))

    # out of bounds
    df = DataFrame(x=[1, 2, 3, 10], y=[1, 2, 3, 4])
    xs(p) = axis(p).plots[1].args[1]
    q = ggplot(df, @aes(x, y)) + geom_point()
    @test xs(q + scale_x_continuous(limits=(1, 5))) == [1, 2, 3, 10]
    @test xs(q + scale_x_continuous(limits=(1, 5), oob="squish")) == [1, 2, 3, 5]
    @test xs(q + scale_x_continuous(limits=(nothing, 5), oob="censor")) == [1, 2, 3]
    @test_throws ArgumentError scale_x_continuous(oob="nope")

    # bins
    b = scale_x_binned(breaks=[2.5, 5])
    @test xs(q + b) == [1.75, 1.75, 3.75, 7.5]
    @test axis(q + b).kwargs[:xticks] == [2.5, 5]
    @test axis(ggplot(df, @aes(x)) + geom_bar() + b).plots[1].args == [[1.75, 3.75, 7.5], [2, 1, 1]]
    @test plot_will_render(p + scale_x_binned() + scale_y_binned("Depth", n_breaks=4))
end
