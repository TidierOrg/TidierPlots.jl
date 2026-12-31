# lines with arrows, and curves. Their shape depends on what the axes look like, so it is calculated in pixels when a
# plot is drawn

struct Arrow
    angle::Float64
    length::Float64
    ends::String
    type::String
end

"""
    arrow(; angle = 30, length = 12, ends = "last", type = "open")

The arrow heads of lines, for the `arrow` argument of [`geom_segment`](@ref), [`geom_curve`](@ref), [`geom_spoke`](@ref),
[`geom_path`](@ref), [`geom_line`](@ref) and [`geom_step`](@ref).

- `angle`: between the line and the sides of the head, in degrees. Smaller numbers make narrower heads
- `length`: of the sides of the head, in pixels
- `ends`: which end of the line has an arrow: "last", "first" or "both"
- `type`: "open" for two lines, or "closed" for a filled triangle

# Examples

```julia
df = DataFrame(x = [1, 2], y = [1, 3], xend = [3, 4], yend = [2, 1]);
ggplot(df, @aes(x, y, xend = xend, yend = yend)) + geom_segment(arrow = arrow(type = "closed"))
```
"""
function arrow(; angle=30, length=12, ends="last", type="open")
    string(ends) in ("last", "first", "both") || throw(ArgumentError("ends should be \"last\", \"first\" or \"both\", not \"$ends\""))
    string(type) in ("open", "closed") || throw(ArgumentError("type should be \"open\" or \"closed\", not \"$type\""))
    return Arrow(angle, length, string(ends), string(type))
end

struct Curve
    curvature::Float64
    angle::Float64
    ncp::Int
end

"""
Internal function. The points of a curve between two points, as in `grid::curveGrob` in R: a part of a circle if `angle` is 90,
and closer to one of the ends otherwise.
"""
function curve_points(a, b, c::Curve)
    (x1, y1), (x2, y2) = a, b
    (abs(c.curvature) < 1e-4 || hypot(x2 - x1, y2 - y1) < 1e-6) && return [a, b]
    xm, ym, θ = (x1 + x2) / 2, (y1 + y2) / 2, deg2rad(c.angle)
    turn((x, y), (ox, oy), angle) = (ox + (x - ox) * cos(angle) - (y - oy) * sin(angle), oy + (y - oy) * cos(angle) + (x - ox) * sin(angle))
    # the region with the two points in its corners, turned so that its sides follow the axes, and made square
    corner = turn((x1, y1), (xm, ym), θ)
    β = -atan((corner[2] - y1) / (corner[1] - x1))
    u, v = turn((x2, y2), (x1, y1), β)
    scale = (v - y1) / (u - x1)
    abs(scale) < 1e-6 && return [a, b]
    p, q = (x1 * scale, y1), (u * scale, v)
    origin = c.curvature - c.curvature / (2 * sin(atan(c.curvature))^2)
    mx, my = (p[1] + q[1]) / 2, (p[2] + q[2]) / 2
    dx, dy = origin * (q[1] - p[1]) / 2, origin * (q[2] - p[2]) / 2
    center = (mx + dy, my - dx)
    direction = sign(c.curvature)
    whole = π + sign(origin * direction) * 2 * atan(abs(origin))
    return map(range(0, direction * whole; length=c.ncp + 2)) do t
        x, y = turn(p, center, t)
        Point2f(turn((x / scale, y), (x1, y1), -β)...)
    end
end

function arrow_head(tip, from, a::Arrow)
    d = tip - from
    θ, α = atan(d[2], d[1]), deg2rad(a.angle)
    side(s) = tip - Point2f(a.length * cos(θ + s * α), a.length * sin(θ + s * α))
    return [side(1), tip, side(-1)]
end

# the point where an arrow head starts, from the end of a line
function head_direction(points, a::Arrow)
    tip = points[end]
    i = findlast(p -> hypot((p - tip)...) > 0.5 * a.length, points)
    return isnothing(i) ? points[1] : points[i]
end

Makie.@recipe ArrowPath (positions,) begin
    "The number of points of each line"
    lengths = nothing
    arrow = nothing
    curve = nothing
    "One color, or one for each line"
    color = :black
    linewidth = 1.5
    linestyle = nothing
    linecap = :butt
    joinstyle = :miter
    miter_limit = pi / 3
    alpha = 1.0
end

Makie.conversion_trait(::Type{<:ArrowPath}) = Makie.PointBased()

function arrow_path_specs(points, lengths, arrow, curve, color, linewidth; look...)
    specs = Makie.PlotSpec[]
    stop = 0
    for (i, n) in enumerate(something(lengths, [length(points)]))
        line = Point2f[p for p in points[stop+1:stop+n]]
        stop += n
        one(v) = v isa AbstractVector ? v[i] : v
        (length(line) > 1 && all(p -> all(isfinite, p), line)) || continue
        isnothing(curve) || (line = Point2f.(curve_points(line[1], line[end], curve)))
        width = one(linewidth)
        if !isnothing(arrow)
            for (is_last, wanted) in ((true, arrow.ends != "first"), (false, arrow.ends != "last"))
                wanted || continue
                ordered = is_last ? line : reverse(line)
                from = head_direction(ordered, arrow)
                from == ordered[end] && continue
                head = arrow_head(ordered[end], from, arrow)
                if arrow.type == "closed"
                    push!(specs, Makie.PlotSpec(:Poly, head; color=one(color), space=:pixel, alpha=look[:alpha], strokewidth=0))
                    # the line would be wider than the tip
                    d = ordered[end] - ordered[end-1]
                    back = min(arrow.length * cosd(arrow.angle), hypot(d...)) / 2
                    ordered[end] -= Point2f(d ./ hypot(d...) .* back)
                    is_last || (line = reverse(ordered))
                else
                    push!(specs, Makie.PlotSpec(:Lines, head; color=one(color), linewidth=width, space=:pixel,
                        joinstyle=look[:joinstyle], miter_limit=0.1, linecap=look[:linecap], alpha=look[:alpha]))
                end
            end
        end
        pushfirst!(specs, Makie.PlotSpec(:Lines, line; color=one(color), linewidth=width, space=:pixel, look...))
    end
    return specs
end

function Makie.plot!(p::ArrowPath)
    Makie.add_constant!(p.attributes, :space, :data)
    Makie.register_projected_positions!(p, Point2f; input_name=:positions, output_name=:pixels, output_space=:pixel)
    inputs = [:pixels, :lengths, :arrow, :curve, :color, :linewidth, :linestyle, :linecap, :joinstyle, :miter_limit, :alpha]
    map!(p, inputs, :specs) do points, lengths, arrow, curve, color, linewidth, linestyle, linecap, joinstyle, miter_limit, alpha
        arrow_path_specs(points, lengths, arrow, curve, color, linewidth; linestyle, linecap, joinstyle, miter_limit, alpha)
    end
    Makie.plotlist!(p, p.specs)
    return p
end

Makie.data_limits(p::ArrowPath) = Makie.Rect3d(p.positions[])
Makie.boundingbox(p::ArrowPath, space::Symbol=:data) = Makie.apply_transform_and_model(p, Makie.data_limits(p))

"""
Internal function. The same lines with arrows, or as curves.
"""
function add_arrows(l::LayerSpec, arrow, curve)
    l.visual in (:Lines, :LineSegments, :Stairs) || throw(ArgumentError("Only lines can have an arrow."))
    isnothing(arrow) || arrow isa Arrow || throw(ArgumentError("Use arrow() for the arrows of lines."))
    x, y = l.args[1], l.args[2]
    k = Dict{Symbol,Any}(k => v for (k, v) in l.kwargs if k in accepted_options_by_type(:ArrowPath))
    l.visual == :Stairs && ((x, y) = _stair_corners(x, y, Symbol(get(l.kwargs, :step, :pre))))
    segments = l.visual == :LineSegments
    k[:lengths] = segments ? fill(2, length(x) ÷ 2) : [length(x)]
    for a in (:color, :linewidth)
        v = get(k, a, nothing)
        v isa AbstractVector && (k[a] = segments ? (length(v) == length(x) ? v[1:2:end] : v) : first(v))
    end
    k[:arrow], k[:curve] = arrow, curve
    return LayerSpec(:ArrowPath, Any[Float64.(x), Float64.(y)], k)
end

function handle_curve(aes_dict, args_dict, required_aes, plot_data)
    args_dict["curve"] = Curve(pop!(args_dict, "curvature", 0.5), pop!(args_dict, "angle", 90), pop!(args_dict, "ncp", 50))
    return handle_segment(aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_curve(aes(...), ...)
    geom_curve(plot::GGPlot, aes(...), ...)

Draw curves from one point to another.

# Required Aesthetics

- `x`, `y`: the start of the curve
- `xend`, `yend`: the end of the curve

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`, `linewidth`, `linetype`

# Optional Arguments

- `curvature=0.5`: how much the line is curved. 1 is half a circle, 0 is a straight line. Curves turn to the right if this is
  positive, and to the left if it is negative
- `angle=90`: between 0 and 180. The curve is closer to its start for smaller numbers, and closer to its end for larger ones
- `ncp=50`: the number of points between the ends of the curve
- `arrow`: see [`arrow`](@ref)
- `color` / `colour`, `linewidth`, `linetype`, `lineend`, `linejoin`, `alpha`

# Examples

```julia
penguins = penguins_data();
df = DataFrame(x = 35, y = 20.5, xend = 45, yend = 15);

ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) +
    geom_point() +
    geom_curve(@aes(x = x, y = y, xend = xend, yend = yend), data = df, curvature = -0.2, arrow = arrow(), color = "red")
```
"""
geom_curve = geom_template("geom_curve", ["x", "y", "xend", "yend"], :LineSegments;
    pre_function=handle_curve, grouping_aes=[:color, :colour])

function handle_spoke(aes_dict, args_dict, required_aes, plot_data)
    function value(k)
        haskey(aes_dict, k) && return Float64.(evaluate_aes(pop!(aes_dict, k), plot_data))
        haskey(args_dict, string(k)) || throw(ArgumentError("geom_spoke needs the aesthetic $k"))
        return fill(Float64(pop!(args_dict, string(k))), nrow(plot_data))
    end
    angle, radius = value(:angle), value(:radius)
    plot_data = copy(plot_data)
    plot_data.__xend = evaluate_aes(aes_dict[:x], plot_data) .+ cos.(angle) .* radius
    plot_data.__yend = evaluate_aes(aes_dict[:y], plot_data) .+ sin.(angle) .* radius
    aes_dict[:xend], aes_dict[:yend] = :__xend => identity, :__yend => identity
    return handle_segment(aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_spoke(aes(...), ...)
    geom_spoke(plot::GGPlot, aes(...), ...)

Draw line segments that are given by a point, an angle and a length, such as the direction and speed of the wind.

# Required Aesthetics

- `x`, `y`: the start of the segment
- `angle`: in radians, starting from the right
- `radius`: the length, in data units

`angle` and `radius` can also be arguments, if they are the same for all segments.

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`, `linewidth`

# Optional Arguments

- `arrow`: see [`arrow`](@ref)
- `color` / `colour`, `linewidth`, `linetype`, `lineend`, `alpha`

# Examples

```julia
df = DataFrame(x = repeat(1:10, 10), y = repeat(1:10, inner = 10), angle = 2π .* rand(100), speed = 0.2 .+ rand(100) ./ 2);
p = ggplot(df, @aes(x, y)) + geom_point()

p + geom_spoke(@aes(angle = angle), radius = 0.5)
p + geom_spoke(@aes(angle = angle, radius = speed), arrow = arrow(length = 5))
```
"""
geom_spoke = geom_template("geom_spoke", ["x", "y", "angle", "radius"], :LineSegments;
    pre_function=handle_spoke, grouping_aes=[:color, :colour])

const _joinstyles = Dict("mitre" => :miter, "miter" => :miter, "round" => :round, "bevel" => :bevel)

# issue 218
@testitem "curves, spokes and arrows" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    curve(a, b, args...) = TidierPlots.curve_points(Point2f(a...), Point2f(b...), TidierPlots.Curve(args...))
    distance(p, q) = hypot((p .- q)...)

    # a part of a circle, whose height is the curvature times half the distance
    c = curve((0, 0), (2, 0), 0.5, 90, 49)
    @test distance(c[1], (0, 0)) < 1e-6 && distance(c[end], (2, 0)) < 1e-6
    @test abs(c[26][1] - 1) < 1e-5 && abs(c[26][2]) ≈ 0.5
    half = curve((0, 0), (2, 0), 1, 90, 49)
    @test all(p -> distance(p, (1, 0)) ≈ 1, half)
    # to the other side, and at any angle
    other = curve((0, 0), (2, 0), -0.5, 90, 49)
    @test other[26][2] ≈ -c[26][2]
    for b in ((0, 2), (1, 3), (-2, 1), (-1, -1), (3, -2)), angle in (90, 30, 150)
        d = curve((0, 0), b, 0.5, angle, 20)
        @test all(p -> all(isfinite, p), d) && distance(d[end], b) < 1e-4
    end
    @test curve((0, 0), (2, 0), 0, 90, 5) == [Point2f(0, 0), Point2f(2, 0)]

    df = DataFrame(x=[1, 2, 3], y=[1, 2, 1], xend=[2, 3, 4], yend=[2, 1, 2], g=["a", "b", "a"], v=[1.0, 2, 3])
    p = ggplot(df, @aes(x, y, xend = xend, yend = yend))
    s = only(drawn(p + geom_segment(arrow=arrow(), color="red")))
    @test s.type == :ArrowPath && s.kwargs[:lengths] == [2, 2, 2]
    spoke = only(drawn(ggplot(df, @aes(x, y)) + geom_spoke(angle=pi / 2, radius=0.5)))
    @test spoke.args[2] ≈ [1, 1.5, 2, 2.5, 1, 1.5]

    line = ggplot(df, @aes(x, y))
    for q in (p + geom_curve(), p + geom_curve(@aes(color = g), curvature=-0.3, arrow=arrow(type="closed", ends="both")),
        p + geom_segment(@aes(color = v), arrow=arrow(length=20, angle=15)), p + geom_curve(arrow=arrow()) + coord_flip(),
        p + geom_curve(arrow=arrow()) + scale_x_log10() + facet_wrap(:g), line + geom_line(arrow=arrow(ends="first")),
        line + geom_path(arrow=arrow(), linetype="dashed"), line + geom_step(arrow=arrow()), p + geom_segment(arrow=arrow()) + coord_polar(),
        line + geom_spoke(@aes(angle = v, radius = x), arrow=arrow()),
        line + geom_line(linewidth=10, lineend="round", linejoin="mitre"), p + geom_segment(linewidth=10, lineend="square"))
        @test plot_will_render(q)
    end
    # the axes show all of the points
    ax = Makie.plot(TidierPlots.as_GridLayout(p + geom_segment(arrow=arrow()))).figure.content[1]
    @test ax.finallimits[].origin[1] < 1 && ax.finallimits[].origin[1] + ax.finallimits[].widths[1] > 4
    @test_throws ArgumentError arrow(ends="nope")
    @test_throws ArgumentError draw_ggplot(line + geom_line(arrow=true))
    @test_throws "angle" draw_ggplot(line + geom_spoke(radius=1))
end
