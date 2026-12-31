# the bins of a dot plot, for the sorted values `v`: a new one starts when a value does not fit into the last one
function density_bins(v, binwidth)
    bin, n, stop = similar(v, Int), 0, -Inf
    for (i, x) in enumerate(v)
        if x >= stop
            stop = x + binwidth + 1e-8 * binwidth
            n += 1
        end
        bin[i] = n
    end
    return bin
end

"""
Internal function. The centers of the bins that values are in, one for each value.
"""
function dot_bins(v, binwidth, method, origin, right)
    if method == "dotdensity"
        order = sortperm(v)
        bin = similar(v, Int)
        bin[order] = density_bins(v[order], binwidth)
        return [(minimum(v[bin.==b]) + maximum(v[bin.==b])) / 2 for b in bin]
    end
    start = something(origin, floor(minimum(v) / binwidth) * binwidth)
    index = right ? ceil.(Int, (v .- start) ./ binwidth .- 1e-9) .- 1 : floor.(Int, (v .- start) ./ binwidth .+ 1e-9)
    return start .+ (max.(index, right ? 0 : typemin(Int)) .+ 0.5) .* binwidth
end

# how far each of n dots is from the start of the stack, in dots
function stack_places(n, stackdir, ratio)
    k = 1:n
    stackdir == "up" && return (k .- 1) .* ratio .+ 0.5
    stackdir == "down" && return -((k .- 1) .* ratio .+ 0.5)
    middle = (n - 1) / 2
    return (k .- 1 .- (stackdir == "center" ? middle : floor(middle))) .* ratio
end

function compute_dots(aes_dict, args_dict, required_aes, plot_data)
    take(k, default) = something(pop!(args_dict, k, nothing), default)
    one_of(k, default, choices) = (v = string(take(k, default)); v in choices ? v :
                                   throw(ArgumentError("$k should be $(join(repr.(choices), ", ", " or ")), not \"$v\"")))
    method = one_of(:method, "dotdensity", ("dotdensity", "histodot"))
    axis = one_of(:binaxis, "x", ("x", "y"))
    stackdir = one_of(:stackdir, "up", ("up", "down", "center", "centerwhole"))
    positions = one_of(:binpositions, "bygroup", ("bygroup", "all"))
    ratio, dotsize = Float64(take(:stackratio, 1)), Float64(take(:dotsize, 1))
    stackgroups, origin, right = take(:stackgroups, false), pop!(args_dict, :origin, nothing), take(:right, true)
    col = Symbol(axis)
    hasproperty(plot_data, col) || throw(ArgumentError("geom_dotplot with binaxis = \"$axis\" needs the aesthetic $axis"))
    _is_discrete(plot_data[!, col]) && throw(ArgumentError("geom_dotplot needs numbers on the $axis axis"))

    # bins are equally wide on the scale of the axis
    f, inverse = scale_functions(args_dict, col)
    plot_data = on_scale(plot_data, col, f)
    v = Float64.(plot_data[!, col])
    lo, hi = f.(args_dict[:data_range][col])
    width = pop!(args_dict, :binwidth, nothing)
    if isnothing(width)
        width = hi > lo ? (hi - lo) / 30 : 1.0
        @info "Bin width defaults to 1/30 of the range of the data. Pick a better value with `binwidth`."
    end
    width > 0 || throw(ArgumentError("binwidth should be larger than zero."))
    method == "histodot" && isnothing(origin) && (origin = floor(lo / width) * width)
    codes = group_codes(plot_data)

    # stacks along y start at the bottom, and the ones along x at each place of x
    if axis == "y" && hasproperty(plot_data, :x)
        dodging = string(get(args_dict, :position, "identity")) == "dodge"
        args_dict[:position] = dodging ? "dodge" : "identity"
        base = zeros(nrow(plot_data))
        for b in box_places!(plot_data, dodging ? aes_dict : Dict{Symbol,Pair}(), args_dict)
            base[b.rows] .= b.center
        end
        args_dict[:position] = "identity"
    else
        base = zeros(nrow(plot_data))
    end

    out = DataFrame[]
    cells = collect(zip(base, codes))
    bin_of = zeros(nrow(plot_data))
    together = positions == "all" || stackgroups && method == "dotdensity"
    for cell in (together ? [nothing] : unique(cells))
        rows = isnothing(cell) ? collect(1:length(v)) : findall(==(cell), cells)
        bin_of[rows] = dot_bins(v[rows], width, method, origin, right)
    end
    # dots of a stack: groups are either on top of each other, or have their own one
    stacks = Dict{Any,Vector{Int}}()
    for i in sortperm(codes; alg=Base.Sort.DEFAULT_STABLE)
        push!(get!(stacks, (base[i], round(bin_of[i] / width; digits=6), stackgroups ? 0 : codes[i]), Int[]), i)
    end
    places = zeros(length(v))
    for rows in values(stacks)
        places[rows] = stack_places(length(rows), stackdir, ratio)
    end
    out = select(plot_data, Not(intersect([:x, :y], propertynames(plot_data))))
    center, low, high = inverse.(bin_of), inverse.(bin_of .- width / 2), inverse.(bin_of .+ width / 2)
    out.x, out.y = axis == "x" ? (center, base) : (base, center)
    out.low, out.high, out.places = low, high, places
    args_dict[:makie_options] = Dict{Symbol,Any}(:binaxis => axis, :dotsize => dotsize, :stackdir => stackdir)
    axis == "x" && get!(args_dict, :axis_options, Dict{Symbol,Any}())
    return (aes_dict, args_dict, ["x", "y"], out)
end

# stacks of dots. Their size on the screen is the width of a bin
Makie.@recipe DotStacks (positions,) begin
    low = 0.0
    high = 1.0
    "The distance of each dot from its position, in dots"
    places = 0.0
    dotsize = 1.0
    binaxis = "x"
    stackdir = "up"
    color = :black
    strokecolor = :black
    strokewidth = 0
    alpha = 1.0
end

Makie.conversion_trait(::Type{<:DotStacks}) = Makie.PointBased()

function Makie.plot!(p::DotStacks)
    each(v, n) = v isa AbstractVector ? v : fill(v, n)
    # the edges of the bins are projected with the dots
    map!(p, [:positions, :low, :high, :binaxis], :corners) do points, low, high, axis
        n = length(points)
        at(q, v) = axis == "x" ? Point2f(v, q[2]) : Point2f(q[1], v)
        [Point2f.(points); at.(points, each(low, n)); at.(points, each(high, n))]
    end
    Makie.add_constant!(p.attributes, :space, :data)
    Makie.register_projected_positions!(p, Point2f; input_name=:corners, output_name=:pixels, output_space=:pixel)
    map!(p, [:pixels, :places, :dotsize, :binaxis], [:dots, :sizes]) do pixels, places, dotsize, axis
        n = length(pixels) ÷ 3
        i = axis == "x" ? 1 : 2
        size = [abs(pixels[2n+k][i] - pixels[n+k][i]) * dotsize for k in 1:n]
        move = size .* each(places, n)
        [pixels[k] + (axis == "x" ? Point2f(0, move[k]) : Point2f(move[k], 0)) for k in 1:n], size
    end
    Makie.scatter!(p, p.dots; markersize=p.sizes, marker=:circle, space=:pixel, color=p.color, strokecolor=p.strokecolor,
        strokewidth=p.strokewidth, alpha=p.alpha)
    return p
end

function Makie.data_limits(p::DotStacks)
    points, axis = p.positions[], p.binaxis[]
    ends = vcat(p.low[], p.high[])
    along = extrema(filter(isfinite, ends))
    i = axis == "x" ? 2 : 1
    lo, hi = extrema(q -> q[i], points)
    # the height of stacks on the x-axis has no unit
    a, b = i == 1 ? (lo - 0.5, hi + 0.5) : p.stackdir[] == "up" ? (lo, hi + 1) : p.stackdir[] == "down" ? (lo - 1, hi) : (lo - 0.5, hi + 0.5)
    (x0, x1), (y0, y1) = i == 2 ? (along, (a, b)) : ((a, b), along)
    return Makie.Rect3d((x0, y0, 0), (x1 - x0, y1 - y0, 0))
end
Makie.boundingbox(p::DotStacks, space::Symbol=:data) = Makie.apply_transform_and_model(p, Makie.data_limits(p))

"""
    geom_dotplot(aes(...), ...)
    geom_dotplot(plot::GGPlot, aes(...), ...)

A dot plot has a dot for every observation. Dots are as wide as a bin, and the ones in the same bin are stacked.

# Required Aesthetics

- `x`, or `y` with `binaxis = "y"` (and usually categories as `x`)

# Optional Aesthetics (see [`aes`](@ref))

- `fill`, `color` / `colour` (the outline), `alpha`, `group`

# Optional Arguments

- `binwidth`: the width of the bins. The default is 1/30 of the range of the data. For the method "dotdensity", this is the largest
  width
- `method`: "dotdensity" (default) places bins where the data is, and "histodot" uses bins that are next to each other, like a
  histogram
- `binaxis`: "x" (default) or "y"
- `binpositions`: with "dotdensity", whether the bins are placed for each group ("bygroup", the default) or are the same for "all" groups
- `stackdir`: "up" (default), "down", "center", or "centerwhole" (centered, but with the dots of all stacks in line)
- `stackratio=1`: how close to each other dots are stacked. Dots overlap if it is less than 1
- `dotsize=1`: the size of dots relative to the width of the bins
- `stackgroups=false`: whether dots of different groups are stacked. Otherwise, they can cover each other
- `position`: with `binaxis = "y"`, "dodge" places groups next to each other
- `origin`, `right=true`: with "histodot", where the first bin starts, and whether bins include their right end
- `fill`, `color` / `colour`, `stroke`, `alpha`

# Details

With `binaxis = "x"`, the numbers on the y-axis have no meaning, because the height of a stack depends on the size of the plot. Use
`scale_y_continuous(breaks = nothing)` to hide them. Stacks that are too high for the plot are cut off: use a smaller `binwidth`.

# Examples

```julia
penguins = penguins_data();

ggplot(penguins, @aes(x = bill_length_mm)) + geom_dotplot(binwidth = 0.4)

ggplot(penguins, @aes(x = species, y = bill_length_mm, fill = species)) +
    geom_dotplot(binaxis = "y", stackdir = "center", binwidth = 0.5)
```
"""
geom_dotplot = geom_template("geom_dotplot", ["x", "y"], :DotStacks;
    post_function=compute_dots,
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor),
    grouping_aes=[:color, :strokecolor])

# issue 217
@testitem "geom_dotplot" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    @test TidierPlots.density_bins([1, 1.5, 2.1, 3.2, 3.3], 1) == [1, 1, 2, 3, 3]
    @test TidierPlots.dot_bins([1, 1.5, 2.1], 1, "dotdensity", nothing, true) == [1.25, 1.25, 2.1]
    @test TidierPlots.dot_bins([1, 1.5, 2], 1, "histodot", 0, true) == [0.5, 1.5, 1.5]
    @test TidierPlots.dot_bins([1, 1.5, 2], 1, "histodot", 0, false) == [1.5, 1.5, 2.5]
    @test TidierPlots.stack_places(3, "up", 1) == [0.5, 1.5, 2.5]
    @test TidierPlots.stack_places(3, "down", 0.5) == [-0.5, -1, -1.5]
    @test TidierPlots.stack_places(4, "center", 1) == [-1.5, -0.5, 0.5, 1.5]
    @test TidierPlots.stack_places(4, "centerwhole", 1) == [-1, 0, 1, 2]

    df = DataFrame(x=[1.0, 1.1, 5, 9], g=["a", "b", "a", "b"])
    p = ggplot(df, @aes(x))
    dots = only(drawn(p + geom_dotplot(binwidth=1)))
    @test dots.args[1] == [1.05, 1.05, 5, 9]
    @test dots.kwargs[:places] == [0.5, 1.5, 0.5, 0.5]
    groups = drawn(p + geom_dotplot(aes(fill=:g), binwidth=1, stackgroups=true))
    # a constant is only stored once
    @test sort([(q.args[1], q.kwargs[:places]) for q in groups]) == [([1.05, 5.0], 0.5), ([1.05, 9.0], [1.5, 0.5])]
    @test_logs (:info, r"Bin width") match_mode = :any TidierPlots.as_GridLayout(p + geom_dotplot())

    mass = ggplot(penguins, @aes(species, body_mass_g))
    for q in (p + geom_dotplot(method="histodot", binwidth=2, fill="white", stroke=2), p + geom_dotplot(binwidth=1, dotsize=2, stackratio=0.7),
        mass + geom_dotplot(binaxis="y", stackdir="center", binwidth=50),
        mass + geom_dotplot(aes(fill=:sex), binaxis="y", stackdir="centerwhole", binwidth=80, position="dodge"),
        mass + geom_dotplot(binaxis="y", binpositions="all", binwidth=50) + coord_flip(),
        ggplot(penguins, @aes(body_mass_g)) + geom_dotplot(binwidth=0.01) + scale_x_log10() + facet_wrap(:species))
        @test plot_will_render(q)
    end
    @test_throws ArgumentError draw_ggplot(p + geom_dotplot(stackdir="nope"))
    @test_throws "numbers" draw_ggplot(mass + geom_dotplot())
end
