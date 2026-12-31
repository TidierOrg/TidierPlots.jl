"""
    guide_axis(; title, angle, n_dodge = 1, check_overlap = false, minor_ticks = false, cap = "none", position)
    guide_axis_logticks(; ...)

Options for the labels and ticks of an axis, for `guides(x = ...)` or the `guide` of a scale.

# Arguments

- `title`: the title of the axis
- `angle`: the angle of the labels in degrees, such as 90 or -45
- `n_dodge`: the number of rows (or columns, for `y`) that the labels are spread over
- `check_overlap`: whether labels are left out if there is no room for them. The room is an estimate, for an axis of 500
  pixels
- `minor_ticks`: whether there are ticks between the ones with a label
- `cap`: end the line of the axis at the first and last tick ("both"), or only one of them ("lower" or "upper")
- `position`: the side of the plot: "top", "bottom", "left" or "right"

`guide_axis_logticks` has ticks for the numbers between powers of ten, for an axis with a logarithmic scale.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = species, y = body_mass_g)) + geom_boxplot()
p + guides(x = guide_axis(angle = 45), y = guide_axis(minor_ticks = true, position = "right"))
p + scale_x_discrete(guide = guide_axis(n_dodge = 2))
ggplot(penguins, @aes(x = body_mass_g, y = bill_length_mm)) + geom_point() + scale_x_log10(guide = "axis_logticks")
```
"""
function guide_axis(; title=_not_given, angle=nothing, n_dodge=1, check_overlap=false, minor_ticks=false, cap="none",
    position=nothing)
    cap = cap isa Bool ? (cap ? "both" : "none") : string(cap)
    cap in ("none", "both", "upper", "lower") ||
        throw(ArgumentError("cap should be \"none\", \"both\", \"upper\" or \"lower\", not \"$cap\""))
    n_dodge >= 1 || throw(ArgumentError("n_dodge should be at least 1"))
    options = Dict{Symbol,Any}(:angle => angle, :n_dodge => n_dodge, :check_overlap => check_overlap,
        :minor_ticks => minor_ticks, :cap => cap, :position => position)
    title isa _NotGiven || (options[:title] = title)
    return Guide(:axis, options)
end

function guide_axis_logticks(; kwargs...)
    guide = guide_axis(; minor_ticks=true, kwargs...)
    guide.options[:logticks] = true
    return guide
end

"""
    guide_axis_theta(; title, angle)

Options for the labels of the angle in [`coord_polar`](@ref) and [`coord_radial`](@ref).

# Arguments

- `title`: the title of the axis
- `angle`: the angle of labels in degrees, relative to the circle. Labels with an angle of 0 follow the circle, and with 90 they point
  to its middle. By default all labels are horizontal

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(species, fill = species)) + geom_bar() + coord_radial() + guides(theta = guide_axis_theta(angle = 0))
```
"""
function guide_axis_theta(; title=_not_given, angle=nothing)
    guide = guide_axis(; title)
    isnothing(angle) || (guide.options[:relative_angle] = angle)
    return guide
end

# guides for the angle and radius belong to x or y, depending on the coord
function polar_guides!(opt, coord)
    for (name, axis) in ((:theta, coord.theta), (:r, coord.theta == :x ? :y : :x))
        guide = pop!(opt, Symbol(:_, name, :_guide), nothing)
        isnothing(guide) || coord.kind != :polar || merge!(opt, axis_guide_options(axis, guide))
    end
    # labels can't follow the circle if there is none
    coord.kind == :polar || foreach(k -> delete!(opt, k), (:x_label_angle, :y_label_angle))
    return opt
end

to_axis_guide(g::Guide) = g.kind in (:axis, :none) ? g :
                          throw(ArgumentError("The guide of an axis should be a guide_axis, not a guide for a legend."))
function to_axis_guide(g)
    string(g) == "none" && return guide_none()
    string(g) == "axis" && return guide_axis()
    string(g) == "axis_theta" && return guide_axis_theta()
    string(g) == "axis_logticks" && return guide_axis_logticks()
    throw(ArgumentError("The guide of an axis should be \"axis\", \"axis_logticks\", \"none\" or a guide_axis, not $(repr(g))"))
end
to_axis_guide(::Nothing) = guide_none()

"""
Internal function. The options of a Makie axis for a guide.
"""
function axis_guide_options(axis, g)
    guide, opt = to_axis_guide(g), Dict{Symbol,Any}()
    set(name, value) = (opt[Symbol(axis, name)] = value)
    if guide.kind == :none
        foreach(k -> set(k, false), (:ticksvisible, :ticklabelsvisible))
        return opt
    end
    o = guide.options
    haskey(o, :title) && set(:label, something(o[:title], ""))
    if !isnothing(o[:angle])
        angle = mod(o[:angle] + 180, 360) - 180
        set(:ticklabelrotation, deg2rad(angle))
        # labels end (or start) at the tick
        if axis == :x && angle != 0
            set(:ticklabelalign, (angle > 0 ? :right : :left, abs(angle) == 90 ? :center : :top))
        elseif axis == :y && abs(angle) == 90
            set(:ticklabelalign, (:center, angle > 0 ? :bottom : :top))
        end
    end
    haskey(o, :relative_angle) && set(:_label_angle, o[:relative_angle])
    if o[:minor_ticks]
        set(:minorticksvisible, true)
        get(o, :logticks, false) && set(:minorticks, Makie.IntervalsBetween(9))
    end
    o[:cap] == "none" || set(:trimspine, (o[:cap] in ("both", "lower"), o[:cap] in ("both", "upper")))
    isnothing(o[:position]) || set(:axisposition, Symbol(o[:position]))
    (o[:n_dodge] > 1 || o[:check_overlap]) && set(:_labels, (o[:n_dodge], o[:check_overlap]))
    return opt
end

# ticks with labels that are moved or left out when there are too many of them
struct ArrangedTicks
    ticks::Any
    vertical::Bool
    n_dodge::Int
    check_overlap::Bool
end

function Makie.get_ticks(t::ArrangedTicks, scale, formatter, vmin, vmax)
    values, labels = Makie.get_ticks(t.ticks, scale, formatter, vmin, vmax)
    labels = collect(Any, labels)
    if t.check_overlap && !isempty(values)
        at = scale.(values)
        lo, hi = scale(vmin), scale(vmax)
        # about 7 pixels for a letter and 16 for a line
        size(l) = t.vertical ? 16 : 7 * maximum(length, split(string(l), '\n')) + 8
        kept = Tuple{Float64,Float64}[]
        for i in label_order(length(values))
            middle, half = 500 * (at[i] - lo) / (hi - lo), size(labels[i]) / 2
            if all(k -> abs(k[1] - middle) >= k[2] + half, kept)
                push!(kept, (middle, half))
            else
                labels[i] = ""
            end
        end
    end
    row = 0
    for i in eachindex(labels)
        (t.n_dodge == 1 || labels[i] == "") && continue
        labels[i] = t.vertical ? string(labels[i], "      "^(row % t.n_dodge)) : string("\n"^(row % t.n_dodge), labels[i])
        row += 1
    end
    return values, string.(labels)
end

# as in ggplot2, the first, last and middle labels are the most important ones
function label_order(n)
    order = unique([1; n])
    halves(a, b) = b - a < 2 ? Int[] : (m = (a + b) ÷ 2; [m; halves(a, m); halves(m, b)])
    return n == 0 ? Int[] : [order; halves(1, n)]
end

# issue 252
@testitem "axis guides" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    opt(p) = find_axis(TidierPlots.as_GridLayout(p)).kwargs
    df = DataFrame(x=["a long name $i" for i in 'a':'j'], y=1:10)
    p = ggplot(df, @aes(x, y)) + geom_point()

    angled = p + guides(x=guide_axis(angle=90, title="Name"))
    @test opt(angled)[:xticklabelrotation] ≈ pi / 2
    @test opt(angled)[:xticklabelalign] == (:right, :center)
    @test opt(angled)[:xlabel] == "Name"
    @test opt(p + scale_x_discrete(guide=guide_axis(angle=-45)))[:xticklabelalign] == (:left, :top)
    @test plot_images_equal(p + guides(x="none"), p + scale_x_discrete(guide="none"))
    @test opt(p + guides(y=guide_axis(cap="upper")))[:ytrimspine] == (false, true)
    @test opt(p + guides(y=guide_axis(position="right")))[:yaxisposition] == :right
    @test opt(p + coord_flip() + guides(x=guide_axis(cap="both")))[:ytrimspine] == (true, true)

    shown(p, lo, hi) = Makie.get_ticks(opt(p)[:xticks], identity, Makie.automatic, lo, hi)[2]
    @test shown(p + guides(x=guide_axis(n_dodge=2)), 0, 11)[1:3] == ["a long name a", "\na long name b", "a long name c"]
    few = shown(p + guides(x=guide_axis(check_overlap=true)), 0, 11)
    @test few[1] != "" && few[end] != "" && 3 <= count(!=(""), few) < 10
    @test TidierPlots.label_order(5) == [1, 5, 3, 2, 4]

    m = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point()
    @test opt(m + scale_x_log10(guide="axis_logticks"))[:xminorticksvisible]
    for g in (guides(x=guide_axis(n_dodge=2, check_overlap=true)), guides(y=guide_axis(n_dodge=2, minor_ticks=true, cap=true)),
        scale_x_log10(guide=guide_axis_logticks()))
        @test plot_will_render(m + g)
    end
    @test plot_will_render(p + guides(x=guide_axis(n_dodge=3)))
    @test_throws ArgumentError guides(x="legend")
    @test_throws ArgumentError guides(x=guide_legend())
    @test_throws ArgumentError guide_axis(cap="nope")
end
