"""
    coord_polar(; theta = "x", start = 0, direction = 1)
    coord_polar(plot::GGPlot; ...)

Draw the plot in polar coordinates, with the aesthetic named by `theta` as the angle. Angles
start at the top and run clockwise. [`coord_radial`](@ref) has more options.

# Arguments

- `theta`: the variable that is the angle, "x" or "y"
- `start`: where the angle starts, in radians from the top
- `direction`: 1 for clockwise, -1 for anticlockwise

# Examples

```julia
df = DataFrame(part = ["a", "b", "c"], n = [3, 5, 2]);
# a pie chart is one stacked bar with y as the angle
pie = ggplot(df, @aes(x = "", y = n, fill = part)) + geom_col(width = 1);
pie + coord_polar(theta = "y")
pie + coord_polar(theta = "y", start = pi / 2, direction = -1)
```
"""
function coord_polar(; theta="x", start=0, direction=1, clip="on")
    check_clip(clip)
    direction in (1, -1) || throw(ArgumentError("direction should be 1 or -1, not $direction"))
    return _coord(; kind=:polar, theta=polar_angle(theta), polar=PolarOptions(; start, stop=start + 2π, direction))
end

function polar_angle(theta)
    string(theta) in ("x", "y") || throw(ArgumentError("theta should be \"x\" or \"y\", not $theta"))
    return Symbol(theta)
end

"""
    coord_radial(; theta = "x", start = 0, stop = start + 2pi, inner_radius = 0, ...)
    coord_radial(plot::GGPlot; ...)

Polar coordinates which can be a part of a circle, with a hole in the middle.

# Arguments

- `theta`: the variable that is the angle, "x" or "y"
- `start`, `stop`: where the angle starts and ends, in radians clockwise from the top. (`stop` is `end` in ggplot2, which is not a possible name
  in Julia)
- `thetalim`, `rlim`: limits of the angle and radius
- `expand`: whether there is space between the data and the ends of the axes
- `inner_radius`: size of the hole, from 0 to 1
- `rotate_angle`: whether text turns with the angle
- `r_axis_inside`: whether the labels of the radius are in the panel. A number is the place on the other axis where they are drawn. By default, they are
  next to the panel for a full circle, and at the start of the angle otherwise
- `reverse`: "theta", "r" or "thetar" reverses the direction of the angle, the radius or both

Use `guides(theta = ..., r = ...)` with [`guide_axis_theta`](@ref) and [`guide_axis`](@ref) to change the axes.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(body_mass_g, bill_length_mm, color = species)) + geom_point()
p + coord_radial(start = -0.4pi, stop = 0.4pi, inner_radius = 0.3)

ggplot(penguins, @aes(species, fill = species)) + geom_bar() + coord_radial(expand = false, inner_radius = 0.2)
```
"""
function coord_radial(; theta="x", start=0, stop=nothing, thetalim=nothing, rlim=nothing, expand=true, clip="on",
    r_axis_inside=nothing, rotate_angle=false, inner_radius=0, reverse="none")
    check_clip(clip)
    theta = polar_angle(theta)
    stop = something(stop, start + 2π)
    0 < stop - start <= 2π + 1e-9 || throw(ArgumentError("stop should be larger than start, by at most 2pi"))
    0 <= inner_radius < 1 || throw(ArgumentError("inner_radius should be at least 0 and less than 1"))
    expand isa Bool || throw(ArgumentError("expand should be true or false"))
    string(reverse) in ("none", "theta", "r", "thetar") ||
        throw(ArgumentError("reverse should be \"none\", \"theta\", \"r\" or \"thetar\", not \"$reverse\""))
    turned = theta == :x ? Dict("none" => "none", "theta" => "x", "r" => "y", "thetar" => "xy") : Dict("none" => "none", "theta" => "y", "r" => "x", "thetar" => "xy")
    limits = (_limit(thetalim), _limit(rlim))
    theta == :x || (limits = Base.reverse(limits))
    r_axis = something(r_axis_inside, stop - start < 2π - 1e-6)
    return _coord(; kind=:polar, theta, xlim=limits[1], ylim=limits[2], expand=expand_sides(expand), reverse=turned[string(reverse)],
        polar=PolarOptions(; start, stop, inner=inner_radius, rotate=rotate_angle, r_axis))
end

for f in (:coord_polar, :coord_radial)
    @eval $f(plot::GGPlot; kwargs...) = plot + $f(; kwargs...)
end

# a function that gives the place of a value between the ends of an axis, as a number from 0 to 1
function polar_scale(opt, axis, range, expand)
    f = get(opt, Symbol(axis, :scale), identity)
    limit = get(opt, :limits, nothing)
    limit = limit isa Tuple ? limit[axis == :x ? 1 : 2] : nothing
    given = limit isa Tuple ? limit : (nothing, nothing)
    lo, hi = Float64.(something.(given, range))
    on(v) = try
        Float64(f(v))
    catch e
        e isa DomainError ? NaN : rethrow()
    end
    # bars start at 0, which is 1 on a logarithmic scale of ggplot2
    isfinite(on(lo)) || (lo = min(1.0, hi / 10))
    a, b = on(lo), on(hi)
    a == b && ((a, b) = (a - 0.5, b + 0.5))
    if expand
        margin = get(opt, Symbol(axis, :autolimitmargin), (0.05, 0.05))
        a, b = a - (isnothing(given[1]) ? margin[1] * (b - a) : 0), b + (isnothing(given[2]) ? margin[2] * (b - a) : 0)
    end
    reversed = get(opt, Symbol(axis, :reversed), false)
    share(v) = (s = (on(v) - a) / (b - a); isnan(s) ? (reversed ? 1.0 : 0.0) : reversed ? 1 - s : s)
    back = Makie.inverse_transform(f)
    ends = isnothing(back) ? (lo, hi) : minmax(Float64(back(a)), Float64(back(b)))
    return share, ends, f
end

# Draws the circular axis on an ordinary one, which works in every kind of layout. Everything is
# scaled so that the largest radius is 1, which is about `pixels` long
function polar_axis(layers::Vector{LayerSpec}, coord::CoordOptions, opt::Dict, ranges, look; pixels=150)
    is_x, o = coord.theta == :x, coord.polar
    names = is_x ? (:x, :y) : (:y, :x)
    (share_t, ends_t, scale_t), (share_r, ends_r, scale_r) =
        (polar_scale(opt, name, name == :x ? ranges[1] : ranges[2], !isnothing(coord.expand) && any(coord.expand)) for name in names)
    place(theta, r) = Point2f(r * sin(theta), r * cos(theta)) # clockwise, from the top
    turn = o.stop - o.start
    full = turn > 2π - 1e-6
    angle_at(s) = o.direction * (o.start + turn * clamp(s, 0, 1))
    radius_at(s) = o.inner + (1 - o.inner) * clamp(s, 0, 1)
    angle(v) = angle_at(share_t(v))
    radius(v) = radius_at(share_r(v))
    arc(r) = [place(angle_at(s), r) for s in range(0, 1; length=181)]

    function ticks(axis, scale, ends)
        get(opt, Symbol(axis, :ticklabelsvisible), true) || return Float64[], String[]
        given = get(opt, Symbol(axis, :ticks), nothing)
        values, labels = given isa Tuple ? (collect(given[1]), string.(given[2])) :
                         given isa AbstractVector{<:Real} ? (given, string.(given)) :
                         Makie.get_ticks(something(given, Makie.WilkinsonTicks(5)), scale, get(opt, Symbol(axis, :tickformat), Makie.automatic), ends...)
        return values, labels
    end
    inside(s) = -1e-6 <= s <= 1 + 1e-6
    tv, tl = ticks(names[1], scale_t, ends_t)
    rv, rl = ticks(names[2], scale_r, ends_r)
    # the first and last angle of a circle are the same place
    shown_t = [i for i in eachindex(tv) if inside(share_t(tv[i])) &&
               !(full && share_t(tv[i]) > 1 - 1e-6 && any(v -> abs(share_t(v)) < 1e-6, tv))]
    shown_r = [i for i in eachindex(rv) if inside(share_r(rv[i]))]

    grid = (; color=look(:xgridcolor, RGBA(0, 0, 0, 0.12)), linewidth=look(:xgridwidth, 1))
    fontsize = look(:xticklabelsize, 14)
    text = (; fontsize, color=look(:xticklabelcolor, :black))
    outer = arc(1)
    background = o.inner == 0 ? (full ? outer : [Point2f(0, 0); outer]) :
                 full ? Makie.Polygon(outer, [arc(o.inner)]) : Makie.Polygon([outer; reverse(arc(o.inner))])
    plots = Makie.PlotSpec[Makie.PlotSpec(:Poly, background; color=look(:backgroundcolor, :white))]
    if look(Symbol(names[2], :gridvisible), true)
        append!(plots, [Makie.PlotSpec(:Lines, arc(radius(rv[i])); grid...) for i in shown_r])
    end
    if look(Symbol(names[1], :gridvisible), true)
        append!(plots, [Makie.PlotSpec(:Lines, [place(angle(tv[i]), o.inner), place(angle(tv[i]), 1)]; grid...) for i in shown_t])
    end

    parts(p) = is_x ? (p[1], p[2]) : (p[2], p[1])
    bent(p) = ((t, r) = parts(p); all(isfinite, p) ? place(angle(t), radius(r)) : Point2f(NaN))
    within(p) = ((t, r) = parts(p); inside(share_t(t)) && inside(share_r(r)))
    for l in layers
        if o.rotate && l.visual == :Text
            turned = get(l.kwargs, :rotation, 0.0) .- angle.(l.args[is_x ? 1 : 2])
            l = LayerSpec(:Text, l.args, merge(l.kwargs, Dict{Symbol,Any}(:rotation => Float32.(turned))))
        end
        append!(plots, bend_layer(l, bent, (ends_t, ends_r)[is_x ? [1, 2] : [2, 1]]; within))
    end

    # the panel has room for the labels
    left, right, bottom, top = minimum(first, outer), maximum(first, outer), minimum(last, outer), maximum(last, outer)
    for p in arc(o.inner)
        left, right, bottom, top = min(left, p[1]), max(right, p[1]), min(bottom, p[2]), max(top, p[2])
    end
    edges = [left, right, bottom, top]
    letters(l) = l isa AbstractString ? maximum(length, split(l, '\n')) : 4
    function label!(at, l, direction; rotation=0.0)
        # labels are on the side of their tick that `direction` points to
        d = Makie.rotmatrix2d(-rotation) * direction
        align = ((1 - d[1]) / 2, (1 - d[2]) / 2)
        size = Point2f(0.6 * letters(l), 1.2) .* (fontsize / pixels)
        corners = [Makie.rotmatrix2d(rotation) * (Point2f(x, y) .* size) for x in (-align[1], 1 - align[1]) for y in (-align[2], 1 - align[2])]
        for c in corners
            x, y = at + c
            edges .= (min(edges[1], x), max(edges[2], x), min(edges[3], y), max(edges[4], y))
        end
        push!(plots, Makie.PlotSpec(:Text, [Point2f(at)]; text=[l], align, rotation=Float32(rotation), text...))
    end
    relative = get(opt, Symbol(names[1], :_label_angle), nothing)
    for i in shown_t
        a = angle(tv[i])
        rotation = 0.0
        if !isnothing(relative)
            rotation = mod2pi(deg2rad(relative) - a)
            # no labels upside down
            π / 2 + 1e-6 < rotation < 3π / 2 - 1e-6 && (rotation -= π)
        end
        label!(place(a, 1.04), tl[i], place(a, 1); rotation)
    end
    top_shown = any(k -> o.start - 1e-6 <= 2π * k <= o.stop + 1e-6, -2:2)
    if o.r_axis === false && top_shown
        x = edges[1] - 0.06
        foreach(i -> label!(Point2f(x, radius(rv[i])), rl[i], Point2f(-1, 0)), shown_r)
    else
        a = o.r_axis isa Bool ? angle_at(get(opt, Symbol(names[1], :reversed), false) && !full ? 1 : 0) : angle(o.r_axis)
        side = place(a - o.direction * π / 2, 1)
        foreach(i -> label!(place(a, radius(rv[i])) + 0.03f0 * side, rl[i], side), shown_r)
    end
    margin = 0.03
    labels = Dict{Symbol,Any}(k => v for (k, v) in opt if startswith(string(k), "xlabel") || startswith(string(k), "ylabel") || startswith(string(k), "title") || startswith(string(k), "subtitle"))
    !is_x && ((labels[:xlabel], labels[:ylabel]) = (get(labels, :ylabel, ""), get(labels, :xlabel, "")))
    return Makie.SpecApi.Axis(; plots=plots, aspect=DataAspect(), limits=((edges[1] - margin, edges[2] + margin), (edges[3] - margin, edges[4] + margin)),
        backgroundcolor=:transparent, topspinevisible=false, bottomspinevisible=false,
        leftspinevisible=false, rightspinevisible=false,
        xticksvisible=false, yticksvisible=false, xticklabelsvisible=false, yticklabelsvisible=false,
        xgridvisible=false, ygridvisible=false, xminorgridvisible=false, yminorgridvisible=false,
        labels...)
end

# issue 257
@testitem "polar coordinates" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    df = DataFrame(x=[0.0, 1, 2, 4], y=[0.0, 1, 2, 4], l=["a", "b", "c", "d"])
    p = ggplot(df, @aes(x, y)) + geom_point()
    points(q) = only(s for s in axis(q).plots if s.type == :Scatter).args[1]
    texts(q) = [s for s in axis(q).plots if s.type == :Text]
    q = p + coord_polar()
    @test points(q)[2] ≈ Point2f(0.25, 0) atol = 1e-6
    @test points(p + coord_polar(direction=-1))[2] ≈ Point2f(-0.25, 0) atol = 1e-6
    @test points(p + coord_polar(start=pi / 2))[2] ≈ Point2f(0, -0.25) atol = 1e-6
    @test points(p + coord_radial(expand=false))[2] ≈ Point2f(0.25, 0) atol = 1e-6
    @test !(points(p + coord_radial())[2] ≈ Point2f(0.25, 0))
    @test points(p + coord_radial(expand=false, inner_radius=0.5))[2] ≈ Point2f(0.625, 0) atol = 1e-6
    half = points(p + coord_radial(expand=false, start=-pi / 2, stop=pi / 2))
    @test half[3] ≈ Point2f(0, 0.5) atol = 1e-6
    @test half[4] ≈ Point2f(1, 0) atol = 1e-6
    @test points(p + coord_radial(expand=false, reverse="theta"))[2] ≈ Point2f(-0.25, 0) atol = 1e-6
    @test points(p + coord_radial(expand=false, reverse="r"))[2] ≈ Point2f(0.75, 0) atol = 1e-6
    # points outside of the limits are not drawn
    @test length(points(p + coord_radial(expand=false, rlim=(0, 2)))) == 3
    @test length(points(q + ylim(0, 2))) == 3
    @test length(points(p + coord_radial(expand=false, thetalim=(1, nothing)))) == 3
    @test points(ggplot(DataFrame(x=[0, 1, 4], y=[1.0, 10, 100]), @aes(x, y)) + geom_point() + scale_y_log10() + coord_polar())[2] ≈ Point2f(0.5, 0) atol = 1e-6

    rotated(a, b) = abs(sum(a.data .* Makie.to_rotation(Float32(b)).data)) > 0.9999
    t = p + geom_text(@aes(label = l)) + coord_radial(expand=false, rotate_angle=true)
    @test rotated(only(s for s in texts(t) if length(s.args[1]) == 4).kwargs[:rotation][2], -pi / 2)
    labelled(q, l) = only(s for s in texts(q) if s.kwargs[:text] == [l])
    d = ggplot(df, @aes(l, y)) + geom_col()
    @test rotated(labelled(d + coord_polar() + guides(theta=guide_axis_theta(angle=0)), "a").kwargs[:rotation], -pi / 4)
    @test rotated(labelled(d + coord_polar() + guides(x=guide_axis_theta(angle=90)), "a").kwargs[:rotation], pi / 4)
    @test isempty([s for s in texts(d + coord_polar() + guides(theta="none", r="none"))])
    @test plot_will_render(d + guides(x=guide_axis_theta(angle=90), r="none"))

    @test_throws ArgumentError coord_polar(direction=2)
    @test_throws ArgumentError coord_radial(inner_radius=1)
    @test_throws ArgumentError coord_radial(start=1, stop=0)
    @test_throws ArgumentError coord_radial(reverse="x")
    for r in (true, false, 2), extra in (geom_line(), geom_area(), geom_smooth(method="lm"), geom_hline(yintercept=1), geom_segment(@aes(xend = y, yend = x)))
        @test plot_will_render(p + extra + coord_radial(r_axis_inside=r, stop=pi, inner_radius=0.2, rlim=(1, 3)))
    end
    for g in (geom_violin(), geom_boxplot(), geom_jitter())
        @test plot_will_render(ggplot(penguins, @aes(species, bill_length_mm)) + g + coord_radial(theta="y") + facet_wrap(:sex))
    end
end
