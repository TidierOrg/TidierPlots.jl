"""
    geom_violin(aes(...), ...)
    geom_violin(plot::GGPlot, aes(...), ...)

Represents data as a violin plot: a density that is mirrored, for every category.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Poly)

# Required Aesthetics

- `x` (categories, or numbers)
- `y` (numeric). The violins are horizontal if `y` has the categories

# Optional Aesthetics (see [`aes`](@ref))

- `fill`, `color` / `colour`, `group`: violins of different groups are next to each other
- `dodge`: another name for `group`
- `side`: "left" or "right" to show half of each violin

# Optional Arguments

- `scale`: "area" (default) if all violins have the same area, "count" if the area shows the number of points, and
  "width" if all violins have the same width
- `trim=true`: end the violins at the largest and smallest values
- `draw_quantiles`: a vector of quantiles that are drawn as lines, such as `[0.25, 0.5, 0.75]`
- `quantile_color`, `quantile_linetype`, `quantile_linewidth`: how these lines look
- `show_median=false`: draw a line at the median
- `adjust`, `bw`, `kernel`, `bounds`, `n`: see [`geom_density`](@ref)
- `width`: the width of the violins at a place on the axis, in data units (default: 0.8)
- `dodge_gap=0.03`: the gap between violins that are next to each other
- `position`: "dodge" (default) or "identity"
- `orientation`: "x" or "y", if it is not clear from the data
- `color` / `colour`, `fill`, `alpha`, `linetype`, `linewidth`

# Examples

```julia
penguins = penguins_data();

ggplot(penguins, @aes(x=species, y=bill_length_mm)) +
    geom_violin(draw_quantiles = [0.25, 0.5, 0.75])

ggplot(penguins, @aes(x=bill_length_mm, y=species)) +
    geom_violin(trim = false, scale = "count")

ggplot(penguins, @aes(x=species, y=bill_length_mm, fill=sex)) +
    geom_violin()
```
"""
function geom_violin(args...; kwargs...)
    aes_dict, args_dict = extract_plot_aes(args, kwargs)
    args_dict["geom_name"] = "geom_violin"
    quantiles = pop!(args_dict, "draw_quantiles", nothing)
    line = Dict{Any,Any}(k => pop!(args_dict, name) for (name, k) in ("quantile_color" => "color", "quantile_colour" => "color",
        "quantile_linetype" => "linetype", "quantile_linewidth" => "linewidth", "mediancolor" => "color",
        "medianlinewidth" => "linewidth") if haskey(args_dict, name))
    if pop!(args_dict, "show_median", false)
        quantiles = something(quantiles, [0.5])
    elseif isnothing(quantiles) && !isempty(line)
        quantiles = [0.25, 0.5, 0.75]
    end
    special = Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor, :linewidth => :strokewidth)
    grouping = [:strokecolor, :color, :dodge]
    violin = build_geom(aes_dict, args_dict, ["x", "y"], :Poly;
        pre_function=handle_boxes, post_function=compute_violin, special_aes=special, grouping_aes=grouping)
    isnothing(quantiles) && return violin

    look = ("color", "colour", "strokecolor", "strokecolour", "linewidth", "strokewidth", "linetype", "alpha")
    haskey(line, "color") || (line["color"] = something((get(args_dict, k, nothing) for k in look[1:4])..., "black"))
    get!(line, "linewidth", get(args_dict, "linewidth", 1))
    line_args = merge(Dict{Any,Any}(k => v for (k, v) in args_dict if !(k in (look..., "fill"))), line)
    line_args["geom_name"] = "geom_violin_quantiles"
    line_args["quantiles"] = quantiles isa Real ? [quantiles] : collect(quantiles)
    lines = build_geom(copy(aes_dict), line_args, ["x", "y"], :LineSegments;
        pre_function=handle_boxes, post_function=compute_violin_quantiles, grouping_aes=[:fill, :color, :dodge])
    return [violin, lines]
end

geom_violin(plot::GGPlot, args...; kwargs...) = plot + geom_violin(args...; kwargs...)

@testitem "geom_violin" setup = [TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    # the left, right, bottom and top of each violin
    boxes(p) = [round.((minimum(r)..., maximum(r)...)[[1, 3, 2, 4]]; digits=3) for s in axis(p).plots if s.type == :Poly
                for r in (Rect2f(s.args[1][1].exterior),)]
    p = ggplot(penguins, @aes(x = species, y = bill_length_mm))
    v = p + geom_violin()
    @test plot_will_render(v)
    @test axis(v).kwargs[:xticks] == (1:3, ["Adelie", "Chinstrap", "Gentoo"])

    # trimmed, and as wide as the largest density
    @test length(boxes(v)) == 3
    adelie = extrema(penguins.bill_length_mm[penguins.species.=="Adelie"])
    @test all(boxes(v)[1][3:4] .≈ adelie)
    @test boxes(p + geom_violin(trim=false))[1][3] < adelie[1]
    @test all(b -> b[2] - b[1] ≈ 0.8, boxes(p + geom_violin(scale="width")))
    @test maximum(b -> b[2] - b[1], boxes(v)) ≈ 0.8
    widths = [b[2] - b[1] for b in boxes(p + geom_violin(scale="count"))]
    counts = [count(==(s), penguins.species) for s in ("Adelie", "Chinstrap", "Gentoo")]
    @test widths ≈ 0.8 .* counts ./ maximum(counts) atol = 0.01
    @test_throws ArgumentError axis(p + geom_violin(scale="nope"))

    # horizontal violins
    h = ggplot(penguins, @aes(x = bill_length_mm, y = species)) + geom_violin()
    @test [b[[3, 4, 1, 2]] for b in boxes(h)] == boxes(v)
    @test axis(h).kwargs[:yticks] == (1:3, ["Adelie", "Chinstrap", "Gentoo"])
    @test plot_images_equal(h, p + geom_violin(orientation=:horizontal))
    @test axis(p + geom_violin(orientation=:horizontal)).kwargs[:xlabel] == "bill_length_mm"

    # quantiles
    lines(p) = [s for s in axis(p).plots if s.type == :LineSegments]
    q = lines(p + geom_violin(draw_quantiles=[0.25, 0.5]))
    @test length(q) == 3
    y = penguins.bill_length_mm[penguins.species.=="Adelie"]
    @test unique(q[1].args[2]) ≈ TidierPlots.quantile(y, [0.25, 0.5])
    @test length(lines(p + geom_violin(show_median=true))) == 3
    @test unique(lines(p + geom_violin(quantile_linetype="dashed"))[1].args[2]) ≈ TidierPlots.quantile(y, [0.25, 0.5, 0.75])

    # numbers on the x-axis
    df = DataFrame(x=repeat([2, 10], inner=4), y=[1, 2, 3, 5, 2, 3, 4, 7])
    @test [(b[1] + b[2]) / 2 for b in boxes(ggplot(df, @aes(x, y)) + geom_violin())] ≈ [2, 10]
    df.one = [1, 1, 1, 2, 3, 3, 3, 4]
    @test_logs (:warn, r"fewer than two") match_mode = :any axis(ggplot(df, aes(x=:one => (v -> string.(v)), y=:y)) + geom_violin())
    for g in (geom_violin(side=:left), geom_violin(@aes(fill = sex), color="red", linewidth=2, draw_quantiles=0.5),
        geom_violin(@aes(color = sex), adjust=0.5, kernel="biweight"), geom_violin(datalimits=extrema, npoints=20))
        @test plot_will_render(p + g)
    end
    @test plot_will_render(p + geom_violin() + scale_y_log10() + facet_wrap(:island))
end

@testitem "violins are drawn side by side" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = species, y = bill_length_mm, fill = sex))
    @test plot_images_equal(p + geom_violin(), p + geom_violin(@aes(dodge = sex)))
    @test !plot_images_equal(p + geom_violin(), p + geom_violin(position="identity"))
    @test plot_will_render(p + geom_violin(trim=true, width=0.8))
end
