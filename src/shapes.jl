# the shapes of points in ggplot2, by number and name. They are drawn as outlines with a hole, so that the inside is transparent

# the edge of a line from a to b
function _bar(a, b, w)
    d = b - a
    n = Point2(-d[2], d[1]) / hypot(d...) * w / 2
    return [a - n, b - n, b + n, a + n]
end

function _outline(points, w)
    # the same shape, moved inwards by w
    n = length(points)
    unit(v) = v / hypot(v...)
    inner = map(1:n) do i
        p, before, after = points[i], points[mod1(i - 1, n)], points[mod1(i + 1, n)]
        a, b = unit(p - before), unit(after - p)
        middle = Point2(-a[2] - b[2], a[1] + b[1])
        p + middle * (w / (1 + a[1] * b[1] + a[2] * b[2]))
    end
    return [points, reverse(inner)]
end

function _shape(rings)
    commands = Makie.PathCommand[]
    for r in rings
        push!(commands, Makie.MoveTo(Point2d(r[1])))
        append!(commands, [Makie.LineTo(Point2d(p)) for p in r[2:end]])
        push!(commands, Makie.ClosePath())
    end
    return Makie.BezierPath(commands)
end

# corners at angles in degrees, counterclockwise
_ring(r, angles) = [Point2d(r * cosd(a), r * sind(a)) for a in angles]

const _shape_numbers = let w = 0.075, circle = _ring(0.375, 0:9:351), square = _ring(0.45, 45:90:315), diamond = _ring(0.45, 0:90:270),
    up = [Point2d(0, 0.485), Point2d(-0.4, -0.2425), Point2d(0.4, -0.2425)]

    down = [Point2d(-p[1], -p[2]) for p in up]
    plus(r) = [_bar(Point2d(-r, 0), Point2d(r, 0), w), _bar(Point2d(0, -r), Point2d(0, r), w)]
    cross(r) = [_bar(Point2d(-r, -r), Point2d(r, r), w), _bar(Point2d(-r, r), Point2d(r, -r), w)]
    Dict{Int,Any}(
        0 => _shape(_outline(square, w)), 1 => _shape(_outline(circle, w)), 2 => _shape(_outline(up, w)),
        3 => _shape(plus(0.45)), 4 => _shape(cross(0.32)), 5 => _shape(_outline(diamond, w)), 6 => _shape(_outline(down, w)),
        7 => _shape([_outline(square, w); cross(0.27)]), 8 => _shape([plus(0.45); cross(0.32)]),
        9 => _shape([_outline(diamond, w); plus(0.4)]), 10 => _shape([_outline(circle, w); plus(0.33)]),
        11 => _shape([_outline(_ring(0.45, 90:120:330), w); _outline(_ring(0.45, 30:120:270), w)]),
        12 => _shape([_outline(square, w); plus(0.27)]), 13 => _shape([_outline(circle, w); cross(0.235)]),
        14 => _shape([_outline(square, w); [_bar(p, q, w) for (p, q) in ((square[3], Point2d(0, 0.3)), (Point2d(0, 0.3), square[4]))]]),
        15 => :rect, 16 => :circle, 17 => :utriangle, 18 => _shape([_ring(0.35, 0:90:270)]), 19 => :circle, 20 => _shape([_ring(0.25, 0:9:351)]),
        21 => :circle, 22 => :rect, 23 => :diamond, 24 => :utriangle, 25 => :dtriangle)
end

# the names of numbers 0 to 25
const _shape_number_names = ("square open", "circle open", "triangle open", "plus", "cross", "diamond open", "triangle down open",
    "square cross", "asterisk", "diamond plus", "circle plus", "star", "square plus", "circle cross", "square triangle", "square",
    "circle small", "triangle", "diamond", "circle", "bullet", "circle filled", "square filled", "diamond filled", "triangle filled",
    "triangle down filled")

const _shape_names = Dict{String,Any}(name => name == "diamond" ? :diamond : _shape_numbers[i-1] for (i, name) in enumerate(_shape_number_names))

function to_marker(x::Integer)
    haskey(_shape_numbers, x) && return _shape_numbers[x]
    x >= 32 && return Char(x)
    throw(ArgumentError("The numbers of shapes are 0 to 25, or the code of a character, not $x"))
end
to_marker(x) = x
to_marker(x::AbstractString) = get(_shape_names, x, length(x) == 1 ? only(x) : Symbol(x))

is_shape(x) = !(x isa AbstractString) || length(x) == 1 || haskey(_shape_names, x) || haskey(Makie.default_marker_map(), Symbol(x))

# shapes that have an outline with a color, and a fill
is_filled_shape(x) = x isa Integer ? (x in 21:25) : x isa AbstractString && endswith(x, " filled")

# issue 239
@testitem "shapes and line types by number" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = only(find_axis(TidierPlots.as_GridLayout(p)).plots).kwargs
    df = DataFrame(x=1:26, y=1:26, s=0:25)
    p = ggplot(df, @aes(x, y))
    for s in 0:25
        path = TidierPlots._shape_numbers[s]
        path isa Symbol || @test maximum(Makie.widths(Makie.bbox(path))) < 1
        @test plot_will_render(p + geom_point(shape=s, color="red", size=20))
    end
    @test to_value(drawn(p + geom_point(shape=17))[:marker]) == :utriangle
    @test drawn(p + geom_point(shape="square cross"))[:marker] == TidierPlots._shape_numbers[7]
    @test drawn(p + geom_point(shape="a"))[:marker] == 'a'
    @test drawn(p + geom_point(shape=65))[:marker] == 'A'
    @test_throws ArgumentError draw_ggplot(p + geom_point(shape=26))
    @test drawn(p + geom_point(aes(shape=:s)) + scale_shape_identity())[:marker][1] == TidierPlots._shape_numbers[0]
    @test plot_will_render(p + geom_point(aes(shape=:s)) + scale_shape_identity())

    # a color and a fill
    both = drawn(p + geom_point(shape=21, color="red", fill="blue"))
    @test both[:strokecolor] == Makie.to_color("red") && both[:color] == Makie.to_color("blue")
    hollow = drawn(p + geom_point(shape=21, color="red"))
    @test hollow[:strokecolor] == Makie.to_color("red") && hollow[:color].alpha == 0 && hollow[:strokewidth] == 1

    line(t) = drawn(p + geom_line(linetype=t))[:linestyle]
    @test line(1) == line("solid") && line(2) == line("dashed") && line(6) == line("twodash")
    @test TidierPlots.to_linestyle("1343").value == [0, 1, 4, 8, 11] == TidierPlots.to_linestyle("dotdash").value
    @test_throws ArgumentError line(7)
    g = ggplot(DataFrame(x=[1, 2, 1, 2], y=1:4, g=["a", "a", "b", "b"]), @aes(x, y, linetype = g)) + geom_line()
    @test plot_will_render(g + scale_linetype_manual(values=["F2", 3]))

    # lines that become wider
    wide = drawn(p + geom_line(@aes(linewidth = y)))[:linewidth]
    @test length(wide) == 50 && issorted(wide)
    @test plot_will_render(p + geom_line(@aes(linewidth = y, color = x)))
    @test plot_will_render(p + geom_path(@aes(linewidth = y)) + coord_polar())
end
