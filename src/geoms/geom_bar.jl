# number the rows at each position, so that rows without a group are stacked
function stat_stack_rows(aes_dict, args_dict, required_aes, plot_data)
    if pop!(args_dict, :stack_rows, false)
        at = required_aes[1] == "x" ? :x : :y
        if length(unique(plot_data[!, at])) < nrow(plot_data)
            seen = Dict{Any,Int}()
            plot_data.stack = [seen[v] = get(seen, v, 0) + 1 for v in plot_data[!, at]]
        end
    end
    return (aes_dict, args_dict, required_aes, plot_data)
end

# the share of each row in the rows with the same values of `by`
function add_proportions(counts::DataFrame, by)
    hasproperty(counts, :prop) && return counts
    share(n) = n ./ sum(n)
    isempty(by) && return transform(counts, :count => share => :prop)
    return transform(groupby(counts, by), :count => share => :prop)
end

# geoms that draw one thing for each row can also show the counts of geom_bar
const _count_geoms = ("geom_text", "geom_label", "geom_point", "geom_line", "geom_path", "geom_step", "geom_col")

"""
Internal function. Evaluates the `stat` argument of a geom, before its other functions. With "count", the
rows are counted for each combination of the columns in `aes_dict`, as in `geom_bar`.
"""
function handle_stat(aes_dict, args_dict, plot_data)
    haskey(args_dict, "stat") || return (aes_dict, args_dict, plot_data)
    stat, geom_name = string(pop!(args_dict, "stat")), args_dict["geom_name"]
    stat == (geom_name == "geom_bar" ? "count" : "identity") && return (aes_dict, args_dict, plot_data)
    stat == "identity" && geom_name == "geom_bar" &&
        throw(ArgumentError("geom_bar counts rows. Use geom_col for stat = \"identity\"."))
    stat == "count" && geom_name in _count_geoms ||
        throw(ArgumentError("stat = \"$stat\" is not supported in $geom_name."))
    haskey(aes_dict, :x) == haskey(aes_dict, :y) &&
        throw(ArgumentError("stat = \"count\" requires either an x or y aesthetic, but not both."))

    at, counted = haskey(aes_dict, :x) ? (:x, :y) : (:y, :x)
    weight = pop!(aes_dict, :weight, nothing)
    groups = unique(reduce(vcat, [source_columns(v) for v in values(aes_dict)]; init=args_dict["facet_cols"]))
    counts = isnothing(weight) ? (nrow => :count) : (weight[1] => (w -> sum(weight[2](w))) => :count)
    plot_data = combine(groupby(plot_data, groups; sort=true), counts)
    plot_data = add_proportions(plot_data, setdiff(groups, source_columns(aes_dict[at])))
    aes_dict[counted] = :count => identity
    args_dict["computed"] = [:count, :prop]
    return (aes_dict, args_dict, plot_data)
end

function handle_position(aes_dict::Dict{Symbol,Pair},
    args_dict::Dict{Any,Any}, required_aes::Vector{String}, plot_data::DataFrame)
    # handles defaults and grouping for geom_bar/col

    split_var = nothing

    if haskey(args_dict, "position")
        if args_dict["position"] == "dodge"
            if haskey(aes_dict, :group)
                aes_dict[:dodge] = aes_dict[:group]
                split_var = aes_dict[:dodge][1]
            elseif haskey(aes_dict, :colour)
                aes_dict[:dodge] = aes_dict[:colour]
                split_var = aes_dict[:dodge][1]
            elseif haskey(aes_dict, :color)
                aes_dict[:dodge] = aes_dict[:color]
                split_var = aes_dict[:dodge][1]
            elseif haskey(aes_dict, :fill)
                aes_dict[:dodge] = aes_dict[:fill]
                split_var = aes_dict[:dodge][1]
            end
        elseif !(args_dict["position"] in ("none", "identity"))
            if haskey(aes_dict, :group)
                aes_dict[:stack] = aes_dict[:group]
                split_var = aes_dict[:stack][1]
            elseif haskey(aes_dict, :colour)
                aes_dict[:stack] = aes_dict[:colour]
                split_var = aes_dict[:stack][1]
            elseif haskey(aes_dict, :color)
                aes_dict[:stack] = aes_dict[:color]
                split_var = aes_dict[:stack][1]
            elseif haskey(aes_dict, :fill)
                aes_dict[:stack] = aes_dict[:fill]
                split_var = aes_dict[:stack][1]
            end
        end
    else
        if haskey(aes_dict, :group)
            aes_dict[:stack] = aes_dict[:group]
            split_var = aes_dict[:stack][1]
        elseif haskey(aes_dict, :colour)
            aes_dict[:stack] = aes_dict[:colour]
            split_var = aes_dict[:stack][1]
        elseif haskey(aes_dict, :color)
            aes_dict[:stack] = aes_dict[:color]
            split_var = aes_dict[:stack][1]
        elseif haskey(aes_dict, :fill)
            aes_dict[:stack] = aes_dict[:fill]
            split_var = aes_dict[:stack][1]
        end
    end

    # for geom_bar, we need to summarize counts
    if args_dict["geom_name"] == "geom_bar"
        weight = pop!(aes_dict, :weight, nothing)
        if haskey(aes_dict, :x) && !haskey(aes_dict, :y)
            grouping_var = aes_dict[:x][1]
            aes_dict[:y] = :count => identity
            required_aes = ["x", "y"]
        elseif haskey(aes_dict, :y) && !haskey(aes_dict, :x)
            grouping_var = aes_dict[:y][1]
            aes_dict[:x] = :count => identity
            args_dict["direction"] = "x"
            required_aes = ["y", "x"]
        else
            throw(ArgumentError("geom_bar requires either an x or y aesthetic, but not both."))
        end

        # one bar for every combination of the variables that are used, including facets
        used = vcat([v[1] for (k, v) in aes_dict if v[1] != :count], get(args_dict, "facet_cols", Symbol[]))
        groups = unique(Symbol.(vcat(grouping_var, split_var === nothing ? [] : split_var, used)))
        counts = isnothing(weight) ? (nrow => :count) : (weight[1] => (w -> sum(weight[2](w))) => :count)
        plot_data = combine(groupby(plot_data, groups; sort=true), counts)
        plot_data = add_proportions(plot_data, setdiff(groups, [Symbol(grouping_var)]))
        args_dict["computed"] = [:count, :prop]
    elseif !isnothing(split_var) || haskey(aes_dict, :y)
        # values at the same position are added together when there is nothing to stack them by
        position = get(args_dict, "position", "stack")
        if isnothing(split_var) && position in ("stack", "fill") && haskey(aes_dict, :x)
            args_dict["stack_rows"] = true
        end
    end
    if get(args_dict, "position", "") in ("none", "identity")
        delete!(aes_dict, :stack)
    end
    # ggplot2 gives the width of a whole bar, without a gap
    if haskey(args_dict, "width") && !haskey(args_dict, "gap")
        args_dict["gap"] = 0
    end
    return (aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_col(aes(...), ...)
    geom_col(plot::GGPlot, aes(...), ...)

Represent data as columns.

# Details

The columns are stacked by default, and the behavior can be changed with the "position"
argument. The position can either be "stack" or "dodge". If the argument is "dodge", then a
a grouping variable will also need to be supplied to `aes`. Alternatively you can supply the
grouping variable to `dodge` within the aesthetic.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.BarPlot)

# Required Aesthetics

- `x`
- `y`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`
- `strokecolor` / `strokecolour`
- `dodge`
- `group`

# Optional Arguments

- `just`: where the bar is, from 0 (to the right of its place on the axis) to 1 (to the left). The default is 0.5
- `position`: "stack" (default), "dodge", "fill" or "identity"
- `stroke` / `strokewidth`
- `strokecolor` / `strokecolour`
- `direction`: `:y` (default) or :x
- `dodge_gap`
- `gap`

# Examples

```julia
df = @chain penguins begin
    @group_by(species, sex)
    @summarize(mean_bill_length_mm = mean(bill_length_mm))
    @ungroup()
end

ggplot(df) +
    geom_col(@aes(x = species, y = mean_bill_length_mm))

# dodge using the group and position arguments
ggplot(df) +
    geom_col(@aes(x = species, y = mean_bill_length_mm, group = sex),
             position="dodge")

# dodge using the dodge aesthetic
ggplot(df) +
    geom_col(@aes(x = species, y = mean_bill_length_mm, dodge = sex))

# color based on grouping variable
ggplot(df) +
    geom_col(@aes(x = species, y = mean_bill_length_mm, color = sex))
```
"""
geom_col = geom_template("geom_col", ["x", "y"], :BarPlot;      pre_function=handle_position,
    post_function=stat_stack_rows,
    special_aes=Dict(
        :fill => :color,
        :color => :strokecolor,
        :colour => :strokecolor
    ))

@testitem "geom_col" setup = [TidierPlotsSetup] begin
    using TidierData

    penguins_count = @chain penguins begin
      groupby(:species)
      @summarize(count = n())
      @arrange(species)
    end

    t = ggplot(penguins_count) +
        geom_col(@aes(x = species, y = count))

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :BarPlot,
              penguins_count.count)
          ]; xticks=(1:3, penguins_count.species)
        )
      )
    )

    @test plot_images_equal(t, m)
end


"""
    geom_bar(aes(...), ...)
    geom_bar(plot::GGPlot, aes(...), ...)

Represent the counts of a grouping variable as columns.

# Details

The columns are stacked by default, and the behavior can be changed with the "position"
argument. The position can either be "stack" or "dodge". If the argument is "dodge", then a
a grouping variable will also need to be supplied to `aes`. Alternatively you can supply the
grouping variable to `dodge` within the aesthetic.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.BarPlot)

# Required Aesthetics

- `x` OR `y` (not both)

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`
- `strokecolor` / `strokecolour`
- `dodge`
- `group`

# Optional Arguments

- `just`: where the bar is, from 0 (to the right of its place on the axis) to 1 (to the left). The default is 0.5
- `position`: "stack" (default), "dodge", "fill" or "identity"
- `stroke` / `strokewidth`
- `strokecolor` / `strokecolour`
- `direction`: `:y` (default) or :x
- `dodge_gap`
- `gap`

# Examples

```julia
penguins = penguins_data();
# vertical bar plot
ggplot(penguins) + geom_bar(@aes(x = species))

# horizontal bar plot
ggplot(penguins) + geom_bar(@aes(y = species))

# stacked
ggplot(penguins, @aes(x = species, fill=sex)) + geom_bar()

# dodged
ggplot(penguins, @aes(x = species, dodge = sex)) + geom_bar()
```
"""
geom_bar = geom_template("geom_bar", String[], :BarPlot;
    pre_function=handle_position,
    special_aes=Dict(
        :fill => :color,
        :color => :strokecolor,
        :colour => :strokecolor
    ))

@testitem "geom_bar" setup = [TidierPlotsSetup] begin
    using TidierData

    t = ggplot(penguins) +
        geom_bar(@aes(x = species))

    penguins_count = @chain penguins begin
      groupby(:species)
      @summarize(count = n())
      @arrange(species)
    end

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :BarPlot,
              penguins_count.count)
          ]; ylabel="count", xticks=(1:3, penguins_count.species)
        )
      )
    )

    @test plot_images_equal(t, m)

    penguins_count_by_sex = @chain penguins begin
      groupby([:species, :sex])
      @summarize(count = n())
      @arrange(species)
      @ungroup
    end

    # In geom_bar, fill maps to color. Use guides to suppress the legend for comparison
    t = ggplot(penguins) +
        geom_bar(@aes(x = species, fill = sex), position="dodge") +
        guides(color="none")

    cat_sex = TidierPlots._default_discrete_palette(levelcode.(CategoricalArray(penguins_count_by_sex.sex)))
    cat_spec = levelcode.(CategoricalArray(penguins_count_by_sex.species))
    dodge = levelcode.(CategoricalArray(penguins_count_by_sex.sex))

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :BarPlot,
              cat_spec,
              penguins_count_by_sex.count;
              dodge=dodge,
              color=cat_sex)
          ]; ylabel="count", xticks=(1:3, unique(penguins_count_by_sex.species))
        )
      )
    )

    @test plot_images_equal(t, m)

    @test_throws ArgumentError TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :y => :c => identity,
        :color => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :color => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:stack] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :colour => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:stack] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :group => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:stack] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :fill => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:fill] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :color => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "stack"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:stack] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :colour => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "stack"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:stack] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :group => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "stack"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:stack] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :fill => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "stack"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:fill] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :color => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "dodge"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:dodge] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :colour => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "dodge"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:dodge] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :group => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "dodge"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:dodge] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :x => :b => identity,
        :fill => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "dodge"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:dodge] == (:a => identity)

    ae, ar, r, df = TidierPlots.handle_position(
      Dict{Symbol,Pair}(
        :y => :b => identity,
        :fill => :a => identity
      ),
      Dict{Any,Any}("geom_name" => "geom_bar", "position" => "dodge"),
      ["x"],
      DataFrame(a=["a", "b"], b=[1, 2], c=["c", "d"])
    )

    @test ae[:dodge] == (:a => identity)
    @test ar["direction"] == "x"
    @test r == ["y", "x"]
  end