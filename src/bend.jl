# plots whose axes are not straight: maps and polar coordinates. Layers are turned into polygons, lines and points, whose edges get
# more points, so that they follow the shape of the coordinates

const _point_visuals = (:Scatter, :Text, :TextLabel)

_corners(x0, x1, y0, y1) = Makie.Polygon(Point2d[(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
_as_polygon(p::Makie.Polygon) = Makie.Polygon(Point2d.(p.exterior), Vector{Point2d}[Point2d.(r) for r in p.interiors])
_as_polygon(r::Rect2) = _corners(minimum(r)[1], maximum(r)[1], minimum(r)[2], maximum(r)[2])

"""
Internal function. Turns a layer into layers of polygons (`:Poly` with a vector of them), lines (`:Lines`, with `NaN` between
them), arrows and points. `ranges` are the ends of both axes.
"""
function simplify_layer(l::LayerSpec, ranges)
    v, a, k = l.visual, l.args, l.kwargs
    options(visual, k=k) = Dict{Symbol,Any}(p for p in k if p.first in accepted_options_by_type(visual))
    polygons(shapes, k=options(:Poly)) = [LayerSpec(:Poly, Any[shapes], k)]
    numbers(q) = Float64.(q isa AbstractVector ? q : [q])
    # one line for each pair of points. Colors are given for each line, or for each point
    function segments(x, y, k=options(:Lines))
        n = length(x) ÷ 2
        xs = reduce(vcat, [[x[2i-1], x[2i], NaN] for i in 1:n]; init=Float64[])
        ys = reduce(vcat, [[y[2i-1], y[2i], NaN] for i in 1:n]; init=Float64[])
        out = Dict{Symbol,Any}(k)
        for (name, value) in k
            value isa AbstractVector && name in (:color, :linewidth) || continue
            out[name] = length(value) == n ? repeat(value; inner=3) : reduce(vcat, [[value[2i-1], value[2i], value[2i]] for i in 1:n])
        end
        return [LayerSpec(:Lines, Any[xs, ys], out)]
    end
    if v == :ArrowPath || v in _point_visuals
        return [l]
    elseif v == :Lines
        return [LayerSpec(v, Any[Float64.(a[1]), Float64.(a[2])], k)]
    elseif v == :ScatterLines
        return [LayerSpec(:Lines, Any[Float64.(a[1]), Float64.(a[2])], options(:Lines)), LayerSpec(:Scatter, a, options(:Scatter))]
    elseif v == :LineSegments
        return segments(a[1], a[2])
    elseif v == :Stairs
        x, y = _stair_corners(a[1], a[2], Symbol(get(k, :step, :pre)))
        return [LayerSpec(:Lines, Any[x, y], options(:Lines))]
    elseif v == :BarPlot
        turned = Symbol(get(k, :direction, :y)) == :x
        return polygons([turned ? _corners(y0, y1, x0, x1) : _corners(x0, x1, y0, y1) for (x0, x1, y0, y1) in bar_rectangles(l)])
    elseif v == :Poly
        given = a[1] isa AbstractVector ? a[1] : [a[1]]
        eltype(given) <: Union{Rect2,Makie.Polygon} && return polygons(_as_polygon.(given), k)
        return polygons([Makie.Polygon(Point2d.(given))], k)
    elseif v == :Band
        x, lo, hi = a
        turned = Symbol(get(k, :direction, :x)) == :y
        ring = [Point2d.(x, lo); reverse(Point2d.(x, hi))]
        return polygons([Makie.Polygon(turned ? Point2d.(last.(ring), first.(ring)) : ring)])
    elseif v == :Rangebars
        # the ends of error bars are a part of other layers, or have a length in pixels, which is not drawn here
        at, lo, hi = numbers.(a)
        along, across = repeat(at; inner=2), collect(Iterators.flatten(zip(lo, hi)))
        return Symbol(get(k, :direction, :y)) == :y ? segments(along, across) : segments(across, along)
    elseif v in (:VLines, :HLines, :VSpan, :HSpan)
        i = v in (:VLines, :VSpan) ? 1 : 2
        lo, hi = ranges[3-i]
        from, to = (lo + f * (hi - lo) for f in (get(k, i == 1 ? :ymin : :xmin, 0), get(k, i == 1 ? :ymax : :xmax, 1)))
        if v in (:VSpan, :HSpan)
            return polygons([i == 1 ? _corners(p, q, from, to) : _corners(from, to, p, q) for (p, q) in zip(numbers(a[1]), numbers(a[2]))])
        end
        at = repeat(numbers(a[1]); inner=2)
        other = repeat([from, to], length(at) ÷ 2)
        return i == 1 ? segments(at, other) : segments(other, at)
    elseif v == :ABLines
        x = Float64[ranges[1]...]
        lines = [(x, p .+ q .* x) for (p, q) in Iterators.zip(numbers(a[1]), numbers(a[2]))]
        return segments(reduce(vcat, first.(lines)), reduce(vcat, last.(lines)))
    elseif v == :BoxPlot
        return reduce(vcat, [simplify_layer(s, ranges) for s in box_shapes(l)]; init=LayerSpec[])
    elseif v in (:Heatmap, :Image)
        x, y, z = a
        ends(q, n) = q isa Tuple || length(q) == 2 && n != 2 ? collect(range(q[1], q[2]; length=n + 1)) :
                     length(q) == n + 1 ? collect(q) : (r = value_spacing(q) / 2; [q[1] - r; q .+ r])
        if z isa AbstractMatrix
            ex, ey = ends(x, size(z, 1)), ends(y, size(z, 2))
            shapes = [_corners(ex[i], ex[i+1], ey[j], ey[j+1]) for j in axes(z, 2) for i in axes(z, 1)]
        else
            rx, ry = value_spacing(x) / 2, value_spacing(y) / 2
            shapes = [_corners(p - rx, p + rx, q - ry, q + ry) for (p, q) in zip(x, y)]
        end
        return polygons(shapes, merge(options(:Poly), Dict{Symbol,Any}(:color => vec(z))))
    end
    name = replace(string(v), "DotStacks" => "Dotplot")
    throw(ArgumentError("$name layers can't be drawn with coord_polar or on maps with a projection."))
end

# adds points between two, so that none are further apart than `step`. Calls `add` with an index and a fraction
function munch(add, points, step; closed=false)
    n = length(points)
    for i in 1:n
        add(i, 0.0, points[i])
        i == n && !closed && break
        p, q = points[i], points[mod1(i + 1, n)]
        d = max(abs(q[1] - p[1]) / step[1], abs(q[2] - p[2]) / step[2])
        isfinite(d) || continue
        parts = clamp(ceil(Int, d), 1, 400)
        for t in 1:parts-1
            add(i, t / parts, p + (q - p) * (t / parts))
        end
    end
end

function munched(points, step; closed=false)
    out = Point2d[]
    munch((_, _, p) -> push!(out, p), points, step; closed)
    return out
end

"""
Internal function. The plots of a layer, on axes that are not straight. `place` turns a point of the data into one of the plot, or
one with `NaN` if it can't be seen. `breaks(p, q)` is whether a line can't be drawn between two points of the data.
"""
function bend_layer(l::LayerSpec, place, ranges; breaks=(p, q) -> false, within=p -> true)
    step = Tuple(max(r[2] - r[1], 1e-9) / 100 for r in ranges)
    placed(points) = Point2f[place(p) for p in points]
    out = Makie.PlotSpec[]
    for s in simplify_layer(l, ranges)
        k = s.kwargs
        if s.visual == :Poly
            ring(r) = filter(p -> all(isfinite, p), placed(munched(r, step; closed=true)))
            shapes = [Makie.Polygon(ring(p.exterior), Vector{Point2f}[r for r in ring.(p.interiors) if length(r) > 2]) for p in s.args[1]]
            keep = findall(p -> length(p.exterior) > 2, shapes)
            isempty(keep) && continue
            n = length(shapes)
            each = [name for (name, v) in k if v isa AbstractVector && length(v) == n && !(name == :color && n == 1)]
            pick(v, i) = v isa AbstractVector && length(v) == n ? v[i] : v
            if any(in((:strokewidth, :linestyle)), each)
                # one plot has one kind of outline
                append!(out, [Makie.PlotSpec(:Poly, [shapes[i]]; (name => pick(v, i) for (name, v) in k)...) for i in keep])
            else
                push!(out, Makie.PlotSpec(:Poly, shapes[keep]; (name => pick(v, keep) for (name, v) in k)...))
            end
        elseif s.visual == :Lines
            points = Point2d.(s.args[1], s.args[2])
            index, at = Int[], Point2d[]
            munch(points, step) do i, _, p
                if !isempty(at) && breaks(at[end], p)
                    push!(at, Point2d(NaN))
                    push!(index, i)
                end
                push!(index, i)
                push!(at, p)
            end
            n = length(points)
            line = Point2f[within(p) ? place(p) : Point2f(NaN) for p in at]
            push!(out, Makie.PlotSpec(:Lines, line; (name => v isa AbstractVector && length(v) == n && name != :linestyle ? v[index] : v
                                                          for (name, v) in k)...))
        elseif s.visual == :ArrowPath
            points, lengths, at = Point2d.(s.args[1], s.args[2]), Int[], Point2d[]
            start = 0
            for n in k[:lengths]
                line = points[start+1:start+n]
                isnothing(get(k, :curve, nothing)) && (line = munched(line, step))
                append!(at, line)
                push!(lengths, length(line))
                start += n
            end
            push!(out, Makie.PlotSpec(:ArrowPath, placed(at); merge(k, Dict{Symbol,Any}(:lengths => lengths))...))
        else
            data = Point2d.(Float64.(s.args[1]), Float64.(s.args[2]))
            points = placed(data)
            keep = findall(i -> all(isfinite, points[i]) && within(data[i]), eachindex(points))
            isempty(keep) && continue
            n = length(points)
            push!(out, Makie.PlotSpec(s.visual, points[keep]; (name => v isa AbstractVector && length(v) == n ? v[keep] : v for (name, v) in k)...))
        end
    end
    return out
end
