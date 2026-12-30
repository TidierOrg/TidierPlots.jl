# statistics that change the rows of the data

function compute_manual(d, args_dict)
    f = something(get(args_dict, :fun, nothing), identity)
    extra = NamedTuple(pairs(something(get(args_dict, :args, nothing), (;))))
    # dates are numbers here, as they are on the axis
    out = f(select(d, Not(:group)); extra...)
    isnothing(out) && return DataFrame()
    is_table(out) || throw(ArgumentError("The function of stat_manual should return a DataFrame or another table, not a $(typeof(out))"))
    return DataFrame(out)
end

const _connections = Dict("hv" => [(1, 0), (1, 1)], "vh" => [(0, 1), (1, 1)], "mid" => [(0.5, 0), (0.5, 1)], "linear" => [(1, 1)])

function connection_points(connection)
    if connection isa Union{AbstractString,Symbol}
        return get(_connections, string(connection)) do
            throw(ArgumentError("connection should be \"hv\", \"vh\", \"mid\", \"linear\" or a matrix, not \"$connection\""))
        end
    end
    connection isa AbstractMatrix && size(connection, 2) == 2 ||
        throw(ArgumentError("connection should be a matrix with the columns x and y"))
    return [(r[1], r[2]) for r in eachrow(connection)]
end

function compute_connect(d, args_dict)
    between = connection_points(get(args_dict, :connection, "hv"))
    f, inverse = scale_functions(args_dict, :x)
    g, inverse_y = scale_functions(args_dict, :y)
    d = sort(on_scale(on_scale(d, :x, f), :y, g), :x)
    x, y = Float64.(d.x), Float64.(d.y)
    points = [(x[1], y[1])]
    for i in 2:length(x), (a, b) in between
        push!(points, (x[i-1] + a * (x[i] - x[i-1]), y[i-1] + b * (y[i] - y[i-1])))
    end
    push!(points, (x[end], y[end]))
    points = [p for (i, p) in enumerate(points) if i == 1 || p != points[i-1]]
    return DataFrame(x=inverse.(first.(points)), y=inverse_y.(last.(points)))
end

function compute_aligned(aes_dict, args_dict, required_aes, plot_data)
    everywhere = sort(unique(plot_data.x))
    f = grouped() do g, _
        d = combine(groupby(sort(g, :x), :x), :y => (y -> sum(y) / length(y)) => :y)
        at = [v for v in everywhere if first(d.x) <= v <= last(d.x)]
        y = map(at) do v
            k = searchsortedfirst(d.x, v)
            d.x[k] == v ? Float64(d.y[k]) : d.y[k-1] + (d.y[k] - d.y[k-1]) * (v - d.x[k-1]) / (d.x[k] - d.x[k-1])
        end
        DataFrame(x=at, y=y)
    end
    return f(aes_dict, args_dict, required_aes, plot_data)
end

define_stat("manual", Statistic(grouped(compute_manual), "point", Symbol[]; options=[:fun, :args]), """
    stat_manual(aes(...); fun, args = (;), geom = "point", ...)
    stat_manual(plot::GGPlot, aes(...); ...)

Use a function to calculate what is drawn. `fun` is called with the data of each group, a `DataFrame` with one column for each
aesthetic, and returns a new one. Other columns that it adds can be used with [`after_stat`](@ref). `args` is a NamedTuple of
keyword arguments for the function.

# Examples

```julia
penguins = penguins_data();
ends(d) = d[[argmin(d.x), argmax(d.x)], :]

ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) +
    geom_point(alpha = 0.3) +
    stat_manual(fun = ends, size = 20)
```
""")

define_stat("connect", Statistic(grouped(compute_connect), "path", [:x, :y]; options=[:connection]), """
    stat_connect(aes(...); connection = "hv", geom = "path", ...)
    stat_connect(plot::GGPlot, aes(...); ...)

Connect points in the order of `x`, in other ways than a straight line.

`connection` is "hv" (first horizontal), "vh" (first vertical), "mid" (with a step in the middle), "linear", or a matrix with two
columns. Its rows are the places that the line goes through between two points: 0 is the place of the first one and 1 the place
of the second one, along `x` and `y`.

# Examples

```julia
df = DataFrame(x = 1:5, y = [2, 4, 3, 5, 1]);
p = ggplot(df, @aes(x, y)) + geom_point()

p + stat_connect(connection = "mid")
p + stat_connect(connection = [0.2 0; 0.8 1])
p + stat_connect(geom = "area", alpha = 0.3)
```
""")

define_stat("align", Statistic(compute_aligned, "area", [:x, :y]), """
    stat_align(aes(...); geom = "area", ...)
    stat_align(plot::GGPlot, aes(...); ...)

Give all groups a value at every `x` of the other groups that is between their first and last one, on a straight line between
their own values. This way, areas of groups with different values of `x` can be stacked, as [`geom_area`](@ref) does.

# Examples

```julia
df = DataFrame(g = ["a", "a", "a", "b", "b", "b"], x = [1, 3, 5, 2, 4, 6], y = [2, 5, 1, 3, 6, 7]);
ggplot(df, @aes(x, y, fill = g)) + geom_area()
ggplot(df, @aes(x, y, color = g)) + stat_align(geom = "point")
```
""")

# issue 227
@testitem "small statistics" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    df = DataFrame(x=[1, 2, 2, 4], y=[1, 3, 3, 5], g=["a", "a", "a", "b"])
    p = ggplot(df, @aes(x, y))

    @test only(drawn(p + stat_unique())).args[1] == [1, 2, 4]
    @test plot_will_render(p + geom_point(stat="unique", alpha=0.1))

    middle(d; f=1) = DataFrame(x=f * sum(d.x) / nrow(d), y=sum(d.y) / nrow(d), n=nrow(d))
    @test only(drawn(p + stat_manual(fun=middle))).args[1] == [2.25]
    @test only(drawn(p + stat_manual(fun=middle, args=(f=2,)))).args[1] == [4.5]
    text = drawn(p + stat_manual(@aes(label = after_stat(n), group = g), fun=middle, geom="text"))
    @test [only(q.kwargs[:text]) for q in text] == ["3", "1"]
    hull = p + aes(fill=:g) + stat_manual(fun=d -> vcat(d, d[1:1, :]), geom="polygon")
    @test plot_will_render(hull)
    @test_throws "stat_manual" draw_ggplot(p + stat_manual(fun=d -> 1))

    line(c) = only(drawn(ggplot(DataFrame(x=[0, 2, 4], y=[0, 1, 3]), @aes(x, y)) + stat_connect(connection=c))).args[1:2]
    @test line("hv") == [[0, 2, 2, 4, 4], [0, 0, 1, 1, 3]]
    @test line("vh") == [[0, 0, 2, 2, 4], [0, 1, 1, 3, 3]]
    @test line("mid") == [[0, 1, 1, 3, 3, 4], [0, 0, 1, 1, 3, 3]]
    @test line("linear") == [[0, 2, 4], [0, 1, 3]]
    @test line([0.5 0]) == [[0, 1, 3, 4], [0, 0, 1, 3]]
    @test_throws ArgumentError line("nope")
    dates = DataFrame(d=Date(2020, 1, 1):Day(1):Date(2020, 1, 4), y=1:4)
    @test plot_will_render(ggplot(dates, @aes(d, y)) + stat_connect(connection="mid"))
    @test plot_will_render(p + stat_connect(geom="area", alpha=0.3) + facet_wrap(:g))

    a = DataFrame(g=["a", "a", "b", "b"], x=[1, 3, 2, 4], y=[1, 3, 5, 7])
    points = drawn(ggplot(a, @aes(x, y, color = g)) + stat_align(geom="point"))
    @test sum(length(q.args[1]) for q in points) == 6
    @test plot_will_render(ggplot(a, @aes(x, y, fill = g)) + stat_align())
end
