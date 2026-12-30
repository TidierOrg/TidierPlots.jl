function boxplot_groups(aes_dict::Dict{Symbol,Pair},
    args_dict::Dict{Any,Any}, required_aes::Vector{String}, plot_data::DataFrame)

    if haskey(args_dict, "width") && !haskey(args_dict, "gap")
        args_dict["gap"] = 0
    end
    # ggplot2 names
    haskey(args_dict, "coef") && (args_dict["range"] = pop!(args_dict, "coef"))
    haskey(args_dict, "outliers") && (args_dict["show_outliers"] = pop!(args_dict, "outliers"))
    if !haskey(aes_dict, :x) && haskey(aes_dict, :y)
        aes_dict[:x] = aes_dict[:y][1] => (v -> fill("", length(v)))
    end

    factor_aes = [aes for (aes, v) in aes_dict if _is_discrete(plot_data[!, v[1]])]

    main_factor_aes = :x

    if :y in factor_aes && !(:x in factor_aes)
        required_aes = ["y", "x"]
        args_dict["orientation"] = :horizontal
        main_factor_aes = :y
    end

    # several aesthetics can use the same variable
    dodge_aes = [aes for aes in factor_aes if !same_variable(plot_data, aes_dict[aes], aes_dict[main_factor_aes])]
    dodge_aes = unique(aes -> aes_dict[aes][1], dodge_aes)

    if length(dodge_aes) > 1
        throw(ArgumentError("Too many categorical aes specified, can't select dodge automatically"))
    end

    if length(dodge_aes) != 0
        aes_dict[:dodge] = aes_dict[dodge_aes[1]][1] => identity
    end

    return (aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_boxplot(aes(...), ...)
    geom_boxplot(plot::GGPlot, aes(...), ...)

Compactly displays the distribution of continuous data: the median, the first and third quartiles (the box), the values
that are at most 1.5 times the height of the box away from it (the whiskers), and all other values as points.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.BoxPlot)

# Required Aesthetics

- `x` (categories, or numbers)
- `y` (numeric). The boxes are horizontal if `y` has the categories

# Optional Aesthetics (see [`aes`](@ref))

- `fill`, `color` / `colour`, `group`: boxes of different groups are next to each other. With a `group`, there is one box for
  each group if `x` is continuous
- `dodge`: another name for `group`

# Optional Arguments

- `notch=false`: draw a notch at the median. If the notches of two boxes do not overlap, the medians are probably different
- `notchwidth=0.5`: the width of the notch, relative to the box
- `varwidth=false`: make the width of a box proportional to the square root of the number of points
- `staplewidth=0`: the width of the lines at the ends of the whiskers, relative to the box
- `coef=1.5`: the length of the whiskers. Zero extends them to all of the data
- `outliers=true`: whether outliers are shown
- `outlier_color`, `outlier_shape`, `outlier_size`, `outlier_stroke`, `outlier_alpha`
- `median_color`, `median_linewidth`, `whisker_color`, `whisker_linetype`, `whisker_linewidth`
- `width`: the width of the boxes at a place on the axis, in data units (default: 0.8)
- `dodge_gap=0.03`: the gap between boxes that are next to each other
- `position`: "dodge" (default) or "identity"
- `orientation`: "x" or "y", if it is not clear from the data
- `color` / `colour`, `fill`, `alpha`, `linewidth`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x=species, y=bill_length_mm)) +
    geom_boxplot(notch = true, staplewidth = 0.5)

ggplot(penguins, @aes(y=species, x=bill_length_mm)) +
    geom_boxplot(outlier_color = "red", outlier_shape = "square")

ggplot(penguins, @aes(x=species, y=bill_length_mm, fill=sex)) +
    geom_boxplot()

# a continuous x
ggplot(penguins, aes(x=:bill_length_mm, y=:body_mass_g, group=:bill_length_mm => (x -> round.(x ./ 5)))) +
    geom_boxplot()
```
"""
geom_boxplot = geom_template("geom_boxplot", ["x", "y"], :BoxPlot;
    pre_function=handle_boxplot,
    post_function=compute_boxplot,
    grouping_aes=[:strokecolor, :color, :dodge],
    special_aes=Dict(:fill => :color, :color => :strokecolor, :colour => :strokecolor, :linewidth => :strokewidth))

@testitem "geom_boxplot" setup=[TidierPlotsSetup] begin
    t = ggplot(penguins) +
        geom_boxplot(@aes(x = species, y = bill_length_mm))

    cat_array = CategoricalArrays.CategoricalArray(penguins.species)

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :BoxPlot,
              levelcode.(cat_array),
              penguins.bill_length_mm)
          ]; xticks=(unique(levelcode.(cat_array)),
            unique(cat_array))
        )
      )
    )

    # the same boxes, but white
    @test !plot_images_equal(t, m)
    @test plot_will_render(t)

    ae, ar, r, d = TidierPlots.boxplot_groups(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :y => :c => identity,
        :color => :a => identity
      ),
      Dict(),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:dodge] == (:a => identity)
    @test ar["orientation"] == :horizontal

    @test_throws ArgumentError TidierPlots.boxplot_groups(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :y => :c => identity,
        :color => :a => identity,
        :fill => :d => identity
      ),
      Dict(),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"], d=["e", "f"])
    )

  end

# issue 231
@testitem "options of box plots" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    drawn(p) = axis(p).plots
    p = ggplot(penguins, @aes(species, body_mass_g))
    options(args...; kwargs...) = first(drawn(p + geom_boxplot(args...; kwargs...))).kwargs
    red(c) = RGB(Makie.to_color(c)) == RGB(1, 0, 0)

    @test options(notch=true)[:show_notch]
    @test options(staplewidth=0.5)[:whiskerwidth] == 0.5
    @test !options(outliers=false)[:show_outliers]
    outliers = options(outlier_colour="red", outlier_shape="square", outlier_size=4)
    @test red(outliers[:outliercolor]) && outliers[:marker] == :rect && outliers[:markersize] == 4
    @test RGB(Makie.to_color(options()[:color])) == RGB(1, 1, 1)
    @test Makie.to_color(options(outlier_alpha=0.5)[:outliercolor]).alpha ≈ 0.5

    # width of the boxes
    widths = [b.kwargs[:width] for b in drawn(p + geom_boxplot(varwidth=true))]
    counts = [count(==(s), penguins.species) for s in ("Adelie", "Chinstrap", "Gentoo")]
    @test sort(widths) ≈ sort(0.8 .* sqrt.(counts ./ maximum(counts)))

    # the color aesthetic is for all lines
    colored = drawn(p + geom_boxplot(@aes(color = species)))
    @test length(colored) == 3
    @test length(unique(Makie.to_color(b.kwargs[:strokecolor]) for b in colored)) == 3
    @test all(b -> allequal(Makie.to_color(b.kwargs[k]) for k in (:whiskercolor, :strokecolor, :mediancolor)), colored)

    # a continuous x
    q = ggplot(penguins, aes(x=:bill_length_mm, y=:body_mass_g))
    boxes = drawn(q + geom_boxplot(aes(group=:bill_length_mm => (x -> x .> 45))))
    @test length(boxes) == 2
    @test !haskey(axis(q + geom_boxplot(aes(group=:species))).kwargs, :xticks)
    @test boxes[1].args[1][1] ≈ (minimum(penguins.bill_length_mm) + 45) / 2 atol = 0.2
    numbers = DataFrame(x=repeat([4, 6, 8], inner=5), y=1:15)
    upright = ggplot(numbers, @aes(x, y)) + geom_boxplot()
    @test [first(b.args[1]) for b in drawn(upright)] == [4, 6, 8]
    @test !haskey(axis(upright).kwargs, :xticks)
    @test first(drawn(upright)).kwargs[:width] ≈ 1.6
    sideways = ggplot(numbers, @aes(y, x)) + geom_boxplot(orientation="y")
    @test plot_images_equal(sideways, upright + coord_flip())
    calculated = ggplot(penguins, aes(x=:body_mass_g => (m -> ifelse.(m .> 4000, "heavy", "light")), y=:bill_length_mm)) + geom_boxplot()
    @test axis(calculated).kwargs[:xticks] == (1:2, ["heavy", "light"])

    for g in (geom_boxplot(notch=true, notchwidth=0.3, varwidth=true), geom_boxplot(@aes(fill = sex), position=position_dodge(preserve="total")),
        geom_boxplot(@aes(fill = sex, color = island)), geom_boxplot(coef=0, whisker_linetype="dashed", median_color="blue"))
        @test plot_will_render(p + g)
        @test plot_will_render(p + g + coord_flip())
    end
end
