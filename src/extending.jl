# statistics and positions that are written outside of this package

# a stat_ function that is also a value for the `stat` argument of geoms
struct StatFunction <: Function
    name::String
    stat::Statistic
    defaults::Dict{Symbol,Any} # of the options
end

(s::StatFunction)(args...; geom=s.stat.geom, kwargs...) = stat_layer(s, geom, args...; kwargs...)
(s::StatFunction)(plot::GGPlot, args...; kwargs...) = plot + s(args...; kwargs...)
Base.show(io::IO, s::StatFunction) = print(io, s.name)
Base.show(io::IO, ::MIME"text/plain", s::StatFunction) = print(io, "$(s.name) (a statistic)")

stat_name(stat::StatFunction) = stat
find_stat(name) = _stats[string(name)]
find_stat(s::StatFunction) = s.stat

"""
    stat_template(name, compute; required_aes = ["x", "y"], geom = "point", options = (;), default_aes = (;), by = "group")

Make a new statistic. The result is a function that adds layers, like `stat_bin`. It can also be the `stat` argument of a geom.

# Arguments

- `name`: its name, for messages
- `compute`: a function of a `DataFrame` and the options. The columns are the aesthetics, such as `x`, `y`, `color` and `group`, in the units of the data also if the axis has another scale.
  It returns the `DataFrame` that is drawn instead. Aesthetics with one value in a group, such as its color, are added to the result
- `required_aes`: aesthetics that have to be there
- `geom`: what it draws by default. It can be changed with the argument `geom` of the new function
- `options`: a `NamedTuple` with the names and default values of the arguments of the calculation. `compute` gets these as a `Dict{Symbol,Any}`, together with `:data_range`, which has the range
  of `:x` and `:y` in all groups, and `:scales`, which has the transformations of the axes, such as `log10`
- `default_aes`: aesthetics that show one of the new columns unless they are mapped to something else, such as `(y = :count,)`. This works for `y`, for the `fill` of tiles, bars and polygons, and
  for the `size` of points
- `by`: whether `compute` gets the data of a "group", a "facet", or the whole "layer". For the last two, the result needs a column `group` if it has several, and for a layer it also needs
  the column `facet` of the data

All columns of the result can be used with [`after_stat`](@ref).

# Examples

```julia
# the points at the edge
function hull(data, options)
    p = sort(tuple.(data.x, data.y))
    turn(a, b, c) = (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
    function half(points)
        out = eltype(points)[]
        for q in points
            while length(out) > 1 && turn(out[end-1], out[end], q) <= 0
                pop!(out)
            end
            push!(out, q)
        end
        return out[1:end-1]
    end
    edge = [half(p); half(reverse(p))]
    return DataFrame(x = first.(edge), y = last.(edge))
end
stat_chull = stat_template("stat_chull", hull; geom = "polygon")

penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm, color = species)) + geom_point()
p + stat_chull(alpha = 0.2)
p + geom_path(stat = stat_chull)
```
"""
function stat_template(name::AbstractString, compute::Function; required_aes=["x", "y"], geom="point", options=(;), default_aes=(;), by="group")
    string(by) in ("group", "facet", "layer") || throw(ArgumentError("by should be \"group\", \"facet\" or \"layer\", not \"$by\""))
    defaults = Dict{Symbol,Any}(pairs(options))
    function calculate(data, args)
        out = compute(data, merge(defaults, args))
        out isa AbstractDataFrame || throw(ArgumentError("$name should return a DataFrame, not a $(typeof(out))"))
        return DataFrame(out; copycols=false)
    end
    whole(aes_dict, args_dict, required, data) = (aes_dict, args_dict, required, with_groups(calculate(data, args_dict)))
    f = string(by) == "group" ? grouped(calculate) : string(by) == "facet" ? whole : WholeLayer(whole)
    stat = Statistic(f, string(geom), Symbol.(required_aes); options=collect(keys(defaults)), defaults=Dict{Symbol,Symbol}(pairs(default_aes)))
    return StatFunction(name, stat, defaults)
end

with_groups(d) = (hasproperty(d, :group) || (d.group = ones(Int, nrow(d))); d)

# issue 261
@testitem "new statistics, positions and geoms" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    p = ggplot(penguins, @aes(species, bill_length_mm, color = sex))

    # a statistic
    middle = stat_template("stat_middle", (d, o) -> DataFrame(x=[first(d.x)], y=[o[:f](d.y)], n=[nrow(d)]); options=(f=minimum,))
    r = ggplot(penguins, @aes(body_mass_g, bill_length_mm, color = sex))
    males, females = (penguins.bill_length_mm[penguins.sex.==s] for s in ("male", "female"))
    @test sort(layer_data(r + middle()).y) == sort([minimum(males), minimum(females)])
    @test sort(layer_data(r + middle(f=maximum)).y) == sort([maximum(males), maximum(females)])
    @test layer_data(r + geom_point(stat=middle)).y == layer_data(r + middle()).y
    @test layer_data(r + geom_point(stat=middle, f=maximum)).y == layer_data(r + middle(f=maximum)).y
    @test length(unique(layer_data(r + middle()).color)) == 2
    @test only(unique([q.type for q in drawn(r + middle(@aes(label = after_stat(n)), geom="text"))])) == :Text
    @test nrow(layer_data(middle(r) + facet_wrap(:species))) == 6
    @test plot_will_render(r + middle(size=30))
    @test_throws "Unsupported" draw_ggplot(r + middle(nope=1))
    @test_throws "needs the aesthetic" draw_ggplot(ggplot(penguins, @aes(body_mass_g)) + middle())

    bars = stat_template("stat_rows", (d, o) -> DataFrame(x=[1.0], rows=[nrow(d)]); required_aes=["x"], geom="col", default_aes=(y=:rows,), by="facet")
    s = ggplot(penguins, @aes(body_mass_g)) + facet_wrap(:sex) + bars()
    @test sort(layer_data(s), :PANEL).y == [length(females), length(males)]
    whole = stat_template("stat_whole", (d, o) -> d[1:1, :]; by="layer")
    @test nrow(layer_data(r + whole() + facet_wrap(:sex))) == 1
    @test_throws ArgumentError stat_template("a", identity; by="nope")
    @test_throws "DataFrame" draw_ggplot(r + stat_template("a", (d, o) -> 1)())

    # a position
    up(d) = transform(d, :y => (y -> y .+ 100) => :y)
    @test layer_data(p + geom_point(position=up)).y == penguins.bill_length_mm .+ 100
    right(d) = transform(d, :x => (x -> x .+ 0.25) => :x)
    @test Set(layer_data(p + geom_point(position=right)).x) == Set([1.25, 2.25, 3.25])
    @test plot_will_render(p + geom_point(position=right))
    @test plot_will_render(ggplot(penguins, @aes(species)) + geom_bar(position=right))

    # a geom, with a legend
    geom_dot = geom_template("geom_dot", ["x", "y"], :Scatter; key_glyph="point")
    legends(p) = [b for (_, b) in TidierPlots.as_GridLayout(p).content]
    @test length(legends(r + geom_dot())) == 2
    @test length(legends(r + geom_dot(show_legend=false))) == 1
    @test plot_will_render(r + geom_dot(size=20) + geom_dot(stat=middle))
end
