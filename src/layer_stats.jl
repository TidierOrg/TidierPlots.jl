# Statistics that are used with any geom. Each geom that calculates something also has a function for it, which knows what
# is drawn. The ones here only return data, and the layer is drawn as if that was its data.

"""
Internal function. A statistic for the `stat` argument of geoms. `compute` has the same arguments and results as the
`post_function` of a geom: it gets the aesthetics of all groups in a facet as columns, and returns new ones.
"""
struct Statistic
    compute::Function
    geom::String # what the stat_ function draws
    required::Vector{Symbol}
    options::Vector{Symbol} # arguments that are not for the geom
    defaults::Dict{Symbol,Symbol} # aesthetics that show a calculated variable
    orientation::Symbol # :one if only one axis has data, :category if there are categories on one of them, or :none
end

Statistic(compute, geom, required; options=Symbol[], defaults=Dict{Symbol,Symbol}(), orientation=:none) =
    Statistic(compute, geom, required, options, defaults, orientation)

# a function of the rows of one group, or of one place on the x-axis of a group
function grouped(f; by_x=false)
    return function (aes_dict, args_dict, required_aes, plot_data)
        out = DataFrame[]
        x_values = by_x ? plot_data.x : nothing
        for g in groupby(plot_data, by_x ? [:x, :group] : [:group]; sort=true)
            d = f(DataFrame(g), args_dict)
            nrow(d) == 0 && continue
            by_x && !hasproperty(d, :x) && (d.x = fill(first(g.x), nrow(d)))
            d.group = fill(first(g.group), nrow(d))
            push!(out, d)
        end
        isempty(out) && return (aes_dict, args_dict, required_aes, plot_data[1:0, :])
        out = reduce(vcat, out)
        by_x && x_values isa CategoricalArray && (out.x = CategoricalArray(out.x; levels=levels(x_values)))
        return (aes_dict, args_dict, required_aes, out)
    end
end

function compute_count(aes_dict, args_dict, required_aes, plot_data)
    haskey(aes_dict, :y) && throw(ArgumentError("stat = \"count\" requires either an x or y aesthetic, but not both."))
    total(d) = hasproperty(d, :weight) ? sum(d.weight) : nrow(d)
    a, r, req, out = grouped((d, _) -> DataFrame(count=[total(d)]); by_x=true)(
        aes_dict, args_dict, required_aes, plot_data)
    out.y = copy(out.count)
    nrow(out) == 0 || transform!(groupby(out, :group), :count => (n -> n ./ sum(n)) => :prop)
    return a, r, req, out
end

function compute_bin_summary(aes_dict, args_dict, required_aes, plot_data)
    out, _ = bin_groups(args_dict, plot_data, args_dict[:data_range][:x])
    return (aes_dict, args_dict, required_aes, select!(out, Not(:code)))
end

function compute_density_line(aes_dict, args_dict, required_aes, plot_data)
    a, r, req, out = compute_density(aes_dict, args_dict, required_aes, plot_data)
    out.ymin, out.ymax = zero(out.y), copy(out.y)
    return a, r, req, out
end

function box_summary(d, args_dict)
    y, w = Float64.(d.y), row_weights(d)
    q1, q2, q3 = (weighted_quantile(y, w, q) for q in (0.25, 0.5, 0.75))
    reach = get(args_dict, :coef, get(args_dict, :range, 1.5)) * (q3 - q1)
    inside = reach == 0 ? y : filter(v -> q1 - reach <= v <= q3 + reach, y)
    notch = 1.58 * (q3 - q1) / sqrt(length(y))
    return DataFrame(y=q2, ymin=minimum(inside), lower=q1, middle=q2, upper=q3, ymax=maximum(inside),
        notchlower=q2 - notch, notchupper=q2 + notch, n=length(y))
end

function violin_summary(d, args_dict)
    n, trim, options = density_options!(copy(args_dict))
    y, w = Float64.(d.y), row_weights(d)
    length(unique(y)) < 2 && return DataFrame()
    lo, hi = extrema(y)
    if !something(trim, true)
        h = density_bandwidth(y, options.bw) * options.adjust
        lo, hi = lo - 3h, hi + 3h
    end
    at = collect(range(lo, hi; length=n))
    density = density_at(y, w, at; options...)
    return DataFrame(y=at, density=density, scaled=density ./ maximum(density), ndensity=density ./ maximum(density),
        count=density .* length(y), violinwidth=density ./ maximum(density), n=length(y))
end

# cells as their center and size
function centers_of_cells(f)
    return function (aes_dict, args_dict, required_aes, plot_data)
        # the color of the points is not the color of the cells
        a, r, req, out = f(aes_dict, args_dict, required_aes,
            select(plot_data, Not(intersect([:color, :fill], propertynames(plot_data)))))
        boxes = Rect2d.(out.points)
        out.x = [b.origin[1] + b.widths[1] / 2 for b in boxes]
        out.y = [b.origin[2] + b.widths[2] / 2 for b in boxes]
        out.width, out.height = [b.widths[1] for b in boxes], [b.widths[2] for b in boxes]
        return a, r, req, out
    end
end

function compute_unique(aes_dict, args_dict, required_aes, plot_data)
    return (aes_dict, args_dict, required_aes, unique(plot_data))
end

without_contours(f) = WholeLayer(function (aes_dict, args_dict, required_aes, plot_data)
    get(args_dict, :contour, true) || (args_dict[:geom] = "point")
    return f(aes_dict, args_dict, required_aes, plot_data)
end)

const _density_arguments = collect(_density_options)

const _stats = Dict{String,Statistic}(
    "count" => Statistic(compute_count, "bar", [:x]; defaults=Dict(:y => :count), orientation=:one),
    "bin" => Statistic(compute_bin_summary, "bar", [:x]; defaults=Dict(:y => :count), orientation=:one, options=_bin_options),
    "density" => Statistic(compute_density_line, "area", [:x]; defaults=Dict(:y => :density), orientation=:one,
        options=_density_arguments),
    "ecdf" => Statistic(by_group(compute_ecdf_steps), "step", [:x]; defaults=Dict(:y => :ecdf), orientation=:one, options=[:pad]),
    "boxplot" => Statistic(grouped(box_summary; by_x=true), "boxplot", [:x, :y]; orientation=:category, options=[:coef, :range]),
    "ydensity" => Statistic(grouped(violin_summary; by_x=true), "violin", [:x, :y]; orientation=:category, options=_density_arguments),
    "smooth" => Statistic((a, args, r, d) -> (get!(args, :se, true); compute_smooth(a, args, r, d)), "smooth", [:x, :y]; options=[:method, :level, :se, :span]),
    "quantile" => Statistic(by_group(compute_quantile), "quantile", [:x, :y]),
    "sum" => Statistic(compute_sum, "point", [:x, :y]; defaults=Dict(:size => :n)),
    "qq" => Statistic(by_group(compute_qq), "point", [:sample]),
    "qq_line" => Statistic(by_group(compute_qq_line), "path", [:sample]),
    "bin_2d" => Statistic(centers_of_cells(compute_bin_2d), "tile", [:x, :y]; defaults=Dict(:fill => :count)),
    "bin_hex" => Statistic(centers_of_cells(compute_hex), "hex", [:x, :y]; defaults=Dict(:fill => :count)),
    "contour" => Statistic(compute_surface(false), "contour", [:x, :y, :z]),
    "contour_filled" => Statistic(compute_surface(true), "contour_filled", [:x, :y, :z]),
    "density_2d" => Statistic(without_contours((a...) -> compute_density_grid(a...; filled=false)), "density_2d", [:x, :y]),
    "density_2d_filled" => Statistic(without_contours((a...) -> compute_density_grid(a...; filled=true)), "density_2d_filled", [:x, :y]),
    "unique" => Statistic(compute_unique, "point", Symbol[]))

const _stat_aliases = Dict("bin2d" => "bin_2d", "binhex" => "bin_hex", "hex" => "bin_hex", "summary2d" => "summary_2d", "density2d" => "density_2d",
    "density2d_filled" => "density_2d_filled", "ydens" => "ydensity", "violin" => "ydensity")

function stat_name(stat)
    name = replace(string(stat), r"^stat_" => "")
    name = get(_stat_aliases, name, name)
    name in ("identity", "function") || haskey(_stats, name) ||
        throw(ArgumentError("There is no stat \"$name\". Use \"identity\", $(join(repr.(sort(collect(keys(_stats)))), ", "))"))
    return name
end

# geoms with a statistic of their own, and the geoms that draw the same shape from any data
const _own_stats = Dict{String,Tuple{String,Union{Nothing,String}}}(
    "geom_bar" => ("count", "geom_col"), "geom_histogram" => ("bin", "geom_col"), "geom_freqpoly" => ("bin", "geom_line"),
    "geom_density" => ("density", "geom_area"), "stat_ecdf" => ("ecdf", "geom_step"), "geom_boxplot" => ("boxplot", "geom_boxplot"),
    "geom_violin" => ("ydensity", nothing), "geom_violin_quantiles" => ("ydensity", nothing),
    "geom_smooth" => ("smooth", "geom_line"), "geom_smooth_band" => ("smooth", "geom_ribbon"),
    "geom_quantile" => ("quantile", "geom_path"), "geom_count" => ("sum", "geom_point"), "geom_qq" => ("qq", "geom_point"),
    "geom_qq_line" => ("qq_line", "geom_path"), "geom_bin_2d" => ("bin_2d", "geom_tile"), "geom_hex" => ("bin_hex", "geom_hexagons"),
    "geom_contour" => ("contour", "geom_path"), "geom_contour_filled" => ("contour_filled", "geom_polygon"),
    "geom_density_2d" => ("density_2d", "geom_path"), "geom_density_2d_filled" => ("density_2d_filled", "geom_polygon"))

# Makie calculates the box again. The quantiles of these five values are the values themselves
function handle_calculated_boxes(aes_dict, args_dict, required_aes, plot_data)
    five = (:ymin, :lower, :middle, :upper, :ymax)
    missing_ = [k for k in five if !haskey(aes_dict, k)]
    isempty(missing_) || throw(ArgumentError("Boxes that are already calculated need the aesthetics $(join(missing_, ", "))."))
    values_ = [Float64.(evaluate_aes(pop!(aes_dict, k), plot_data)) for k in five]
    n = nrow(plot_data)
    plot_data = repeat(plot_data, 5)
    plot_data.__box = reduce(vcat, values_)
    delete!(aes_dict, :notchlower)
    delete!(aes_dict, :notchupper)
    aes_dict[:y] = :__box => identity
    for k in ("range", "coef", "varwidth")
        delete!(args_dict, k)
    end
    result = handle_boxplot(aes_dict, args_dict, required_aes, plot_data)
    args_dict["range"] = 0
    return result
end

"""
Internal function. The layer that is drawn if a geom has a `stat` that is not its own one.
"""
function with_stat(geom::Geom)
    haskey(geom.args, "stat") || return geom
    name, stat = geom.args["geom_name"], stat_name(geom.args["stat"])
    own, plain = get(_own_stats, name, ("identity", name))
    # this geom with another statistic can be a geom of its own, such as a histogram
    same = name == "geom_area" ? nothing : get(_geoms_of_stats, (stat, replace(name, "geom_" => "")), nothing)
    if stat != own && !isnothing(same)
        drawn = getfield(TidierPlots, Symbol(same))()
        return Geom(geom.aes, merge(drawn.args, filter(a -> !(first(a) in ("stat", "geom_name")), geom.args)), drawn.required_aes, drawn.special_aes,
            geom.data, drawn.visual, geom.axis_options, drawn.pre_function, drawn.post_function, drawn.grouping_aes)
    end
    args = copy(geom.args)
    if stat == own
        delete!(args, "stat")
    else
        isnothing(plain) && throw(ArgumentError("$name can't be used with stat = \"$stat\"."))
        args["stat"] = stat
    end
    if stat == own || own == "identity"
        return Geom(geom.aes, args, geom.required_aes, geom.special_aes, geom.data, geom.visual, geom.axis_options,
            geom.pre_function, geom.post_function, geom.grouping_aes)
    end
    if plain == "geom_boxplot"
        return Geom(geom.aes, args, ["x", "ymin", "lower", "middle", "upper", "ymax"], geom.special_aes, geom.data, geom.visual,
            geom.axis_options, handle_calculated_boxes, geom.post_function, geom.grouping_aes)
    end
    drawn = getfield(TidierPlots, Symbol(plain))()
    delete!(args, "geom_name")
    plain in ("geom_line", "geom_ribbon") && foreach(k -> delete!(args, k), ("se", "level", "span", stat == "identity" ? "method" : "se"))
    own == "density" && delete!(args, "outline_type")
    return Geom(geom.aes, merge(drawn.args, args), drawn.required_aes, drawn.special_aes, geom.data, drawn.visual, geom.axis_options,
        drawn.pre_function, drawn.post_function, drawn.grouping_aes)
end

# groups are numbered in after_stat, if they were made from several variables
group_numbers(groups) = (order = sort(unique(groups)); [searchsortedfirst(order, g) for g in groups])

# aesthetics that say where something is
const _positions_of_stats = union(_x_positions, _y_positions, [:lower, :upper, :middle, :width, :height, :notchlower, :notchupper])

"""
Internal function. Replaces the data of a layer with the results of its `stat` argument, before anything else is done with it.
"""
function calculate_stat(geom, aes_dict, raw_aes, args_dict, plot_data)
    haskey(args_dict, "stat") || return (aes_dict, args_dict, plot_data)
    name = pop!(args_dict, "stat")
    string(name) == "identity" && return (aes_dict, args_dict, plot_data)
    stat, geom_name = find_stat(name), args_dict["geom_name"]
    lacking = [k for k in stat.required if !haskey(aes_dict, k)]
    isempty(lacking) || throw(ArgumentError("stat = \"$name\" needs the aesthetic$(length(lacking) == 1 ? "" : "s") $(join(lacking, ", "))."))
    nrow(plot_data) == 0 && return (aes_dict, args_dict, plot_data)

    given = DataFrame()
    for (k, mapping) in aes_dict
        given[!, k == :colour ? :color : k] = evaluate_aes(mapping, plot_data)
    end
    args = Dict{Symbol,Any}(Symbol(k) => v for (k, v) in args_dict)
    dates = dates_to_numbers!(given)
    isempty(dates) || (args_dict["date_axes"] = dates)
    groups = [c for c in propertynames(given) if !(c in _positions_of_stats) && !(c in (:label, :text, :sample, :weight, :z, :group)) &&
              _is_discrete(given[!, c])]
    has_group = hasproperty(given, :group)
    has_group || (given.group = isempty(groups) ? fill(1, nrow(given)) :
                                [join(string.(Tuple(row)), "\x1f") for row in eachrow(given[!, sort(groups)])])
    facet_cols = args_dict["facet_cols"]
    isempty(facet_cols) || (given.facet = Tuple.(eachrow(plot_data[!, facet_cols])))

    before = unique(string.(given.group))
    _, result_args, _, out = run_post_function(stat.compute, aes_dict, args, string.(stat.required), given)
    for k in setdiff(keys(args), keys(result_args)) ∪ stat.options
        delete!(args_dict, string(k))
    end
    haskey(result_args, :axis_options) && (args_dict["axis_options"] = result_args[:axis_options])

    dropped = [k for k in setdiff(propertynames(given), propertynames(out), stat.required, _positions_of_stats, [:weight, :facet])]
    isempty(dropped) || @warn "The aesthetic$(length(dropped) == 1 ? "" : "s") $(join(sort(dropped), ", ")) can't be used with stat = \"$name\", because of different values in a group."

    # the data that is drawn: the results, and the variables of the facets
    data = DataFrame()
    aesthetics = Dict{Symbol,Pair}()
    needed = Symbol.(geom.required_aes)
    geom_name in ("geom_col", "geom_tile", "geom_rect", "geom_hexagons") && append!(needed, [:width, :height])
    for col in setdiff(propertynames(out), [:facet])
        hidden = Symbol("__stat_", col)
        data[!, hidden] = out[!, col]
        col in facet_cols || (data[!, col] = col == :group && !has_group ? group_numbers(out.group) : out[!, col])
        used = col in _positions_of_stats ? col in needed :
               col == :group ? has_group || !isempty(geom.grouping_aes) || !issubset(string.(out.group), before) : hasproperty(given, col)
        used && !(col in (:sample, :weight, :z)) && (aesthetics[col] = hidden => identity)
    end
    if !isempty(facet_cols)
        first_rows = Dict{Any,Int}()
        foreach(((i, f),) -> get!(first_rows, f, i), enumerate(given.facet))
        for c in facet_cols
            data[!, c] = plot_data[[first_rows[f] for f in out.facet], c]
        end
    end
    for (k, variable) in stat.defaults
        k == :y && (hasproperty(out, :y) || (aesthetics[:y] = variable => identity))
        fits = k == :size ? geom_name == "geom_point" : k == :fill ? geom_name in ("geom_tile", "geom_raster", "geom_rect", "geom_polygon", "geom_col", "geom_hexagons") : false
        if fits && !haskey(raw_aes, k) && !haskey(args_dict, string(k))
            aesthetics[k] = variable => identity
            raw_aes[k] = after_stat(variable)
        end
    end
    args_dict["computed"] = setdiff(propertynames(out), [:facet])
    return (aesthetics, args_dict, data)
end

# the geoms with the same drawing as a statistic
const _geoms_of_stats = Dict(("count", "bar") => "geom_bar", ("bin", "bar") => "geom_histogram", ("density", "area") => "geom_density",
    ("density", "density") => "geom_density", ("ecdf", "step") => "geom_ecdf", ("ydensity", "violin") => "geom_violin", ("sum", "point") => "geom_count",
    ("qq", "point") => "geom_qq", ("qq_line", "path") => "geom_qq_line", ("bin_2d", "tile") => "geom_bin_2d", ("bin_hex", "hex") => "geom_hex",
    ("contour", "path") => "geom_contour", ("contour_filled", "polygon") => "geom_contour_filled", ("density_2d", "path") => "geom_density_2d",
    ("density_2d_filled", "polygon") => "geom_density_2d_filled", ("quantile", "path") => "geom_quantile")

function geom_by_name(geom)
    geom isa Function && return geom
    name = replace(string(geom), r"^geom_" => "")
    isdefined(TidierPlots, Symbol("geom_", name)) || throw(ArgumentError("There is no geom \"$geom\"."))
    return getfield(TidierPlots, Symbol("geom_", name))
end

function stat_layer(stat, geom, args...; kwargs...)
    if !(geom isa Function)
        name = replace(string(geom), r"^geom_" => "")
        own = get(_geoms_of_stats, (stat, name), nothing)
        isnothing(own) || return getfield(TidierPlots, Symbol(own))(args...; kwargs...)
    end
    return geom_by_name(geom)(args...; stat=stat, kwargs...)
end

# what each statistic calculates, for its documentation
const _stat_docs = Dict(
    "count" => ("The number of rows at each value of `x`", "geom_bar", "`count`, `prop`"),
    "bin" => ("The number of rows in each bin of `x`", "geom_histogram", "`count`, `density`, `ncount`, `ndensity`, `width`"),
    "density" => ("The kernel density of `x`", "geom_density", "`density`, `count`, `scaled`, `ndensity`, `wdensity`, `n`"),
    "boxplot" => ("The numbers that boxplots show: quartiles, and the ends of the whiskers", "geom_boxplot",
        "`ymin`, `lower`, `middle`, `upper`, `ymax`, `notchlower`, `notchupper`, `n`"),
    "ydensity" => ("The density of `y` at each value of `x`, as in violin plots", "geom_violin",
        "`density`, `scaled`, `ndensity`, `count`, `violinwidth`, `n`"),
    "smooth" => ("A model of `y` that follows `x`", "geom_smooth", "`y`, `ymin`, `ymax`, `se`"),
    "quantile" => ("Lines of a quantile regression", "geom_quantile", "`quantile`"),
    "sum" => ("The number of rows at each location", "geom_count", "`n`, `prop`"),
    "qq" => ("The quantiles of `sample`, and the ones of a theoretical distribution", "geom_qq", "`sample`, `theoretical`"),
    "qq_line" => ("The line that points of a quantile plot should follow", "geom_qq_line", "`slope`, `intercept`"),
    "bin_2d" => ("The number of rows in each rectangle of a grid", "geom_bin_2d", "`count`, `density`, `ncount`, `ndensity`, `width`, `height`"),
    "bin_hex" => ("The number of rows in each hexagon of a grid", "geom_hex", "`count`, `density`, `ncount`, `ndensity`, `width`, `height`"),
    "contour" => ("Lines at which `z` is the same", "geom_contour", "`level`, `nlevel`, `piece`"),
    "contour_filled" => ("The areas between two values of `z`", "geom_contour_filled", "`level`, `level_low`, `level_high`, `level_mid`, `nlevel`"),
    "density_2d" => ("Contours of the density of points. With `contour = false`, the density itself on a grid", "geom_density_2d",
        "`level`, `nlevel`, `piece`, or `density`, `ndensity`, `count`, `n`"),
    "density_2d_filled" => ("The areas between contours of the density of points", "geom_density_2d_filled",
        "`level`, `level_low`, `level_high`, `level_mid`, `nlevel`"),
    "ecdf" => ("The share of the data that is at or below each value of `x`", "geom_ecdf", "`ecdf`, `n`"),
    "unique" => ("The data without repeated rows", "geom_point", "none"))

"""
Internal function. Adds a statistic, and the function `stat_name` that makes layers of it.
"""
function define_stat(name, stat::Statistic, docs)
    _stats[name] = stat
    f, geom = Symbol("stat_", name), stat.geom
    @eval $f(args...; geom=$geom, kwargs...) = stat_layer($name, geom, args...; kwargs...)
    @eval $f(plot::GGPlot, args...; kwargs...) = plot + $f(args...; kwargs...)
    @eval @doc $docs $f
    return
end

for (name, (text, documented, variables)) in _stat_docs
    stat = _stats[name]
    define_stat(name, stat, """
        stat_$name(aes(...); geom = "$(stat.geom)", ...)
        stat_$name(plot::GGPlot, aes(...); geom = "$(stat.geom)", ...)

    $text, drawn with any geom. See [`$documented`](@ref $(replace(documented, r"_filled$|_line$" => ""))) for the options of the calculation. The other options are the ones of
    the geom. The same layer can be written as a geom with `stat = "$name"`.

    Aesthetics: $(isempty(stat.required) ? "the ones of the geom" : join(string.("`", stat.required, "`"), ", ")).
    Calculated variables, for [`after_stat`](@ref): $variables.
    """)
end
const stat_bin2d = stat_bin_2d
const stat_binhex = stat_bin_hex
const stat_density2d = stat_density_2d
const stat_density2d_filled = stat_density_2d_filled

"""
    stat_identity(aes(...); geom = "point", ...)

Draw the data as it is, with any geom.
"""
stat_identity(args...; geom="point", kwargs...) = geom_by_name(geom)(args...; stat="identity", kwargs...)
stat_identity(plot::GGPlot, args...; kwargs...) = plot + stat_identity(args...; kwargs...)

# issue 224
@testitem "statistics and geoms" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    bill = ggplot(penguins, @aes(x = bill_length_mm))
    both = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
    mass = ggplot(penguins, @aes(x = species, y = body_mass_g))
    edges = [30, 40, 50, 60]

    # the geom of a statistic is the same as the geom with that statistic
    same(p, a, b) = plot_images_equal(p + a, p + b)
    @test same(bill, stat_bin(bins=edges), geom_histogram(bins=edges))
    @test same(bill, geom_bar(stat="bin", bins=edges), geom_histogram(bins=edges))
    @test same(bill, stat_density(), geom_density())
    @test same(mass, stat_boxplot(), geom_boxplot())
    @test same(both, stat_smooth(method="lm"), geom_smooth(method="lm"))
    @test same(both, stat_bin_2d(bins=5), geom_bin_2d(bins=5))
    @test same(ggplot(penguins, @aes(x = species)), stat_count(), geom_bar())

    # other geoms
    counts = [count(v -> a <= v < b, penguins.bill_length_mm) for (a, b) in zip(edges[1:end-1], edges[2:end])]
    for geom in ("step", "point", "line", geom_line, "geom_text")
        p = bill + stat_bin(@aes(label = after_stat(count)); geom, bins=edges)
        layer = only(drawn(p))
        @test layer.args[1] == [35, 45, 55]
        @test layer.args[2] == counts
    end
    @test sort(unique(reduce(vcat, [q.args[2] for q in drawn(bill + stat_bin(@aes(color = species), geom="line", bins=edges))]))) |> length > 4
    # along the other axis
    turned = only(drawn(ggplot(penguins, @aes(y = bill_length_mm)) + stat_bin(geom="point", bins=edges)))
    @test turned.args[1] == counts && turned.args[2] == [35, 45, 55]

    whiskers = only(drawn(mass + stat_boxplot(geom="errorbar")))
    adelie = penguins.body_mass_g[penguins.species.=="Adelie"]
    @test whiskers.args[2][1] == minimum(adelie)
    @test length(whiskers.args[1]) == 3
    line = only(drawn(both + stat_smooth(geom="line", method="lm")))
    @test line.args[2] ≈ drawn(both + geom_smooth(method="lm"))[2].args[2]
    ribbon = drawn(both + stat_smooth(geom="ribbon"))[1]
    @test all(ribbon.args[2] .< ribbon.args[3])
    @test only(drawn(both + geom_point(stat="unique"))).args[1] |> length == nrow(unique(penguins, [:bill_length_mm, :bill_depth_mm]))
    @test plot_will_render(both + stat_density_2d(@aes(size = after_stat(density)), geom="point", contour=false, n=10))

    # geoms with data that is already calculated
    df = DataFrame(x=["a", "b"], y0=[1, 2], y25=[2, 4], y50=[3, 5], y75=[4, 6], y100=[7, 9])
    boxes = ggplot(df, @aes(x, ymin = y0, lower = y25, middle = y50, upper = y75, ymax = y100)) + geom_boxplot(stat="identity")
    @test sort(drawn(boxes)[1].args[2]) == [1, 2, 3, 4, 7]
    @test plot_will_render(boxes)
    @test plot_will_render(boxes + aes(fill=:x))
    @test plot_images_equal(ggplot(df, @aes(x, y = y50)) + geom_bar(stat="identity"), ggplot(df, @aes(x, y = y50)) + geom_col())
    band = ggplot(df, @aes(x = y0, y = y50, ymin = y25, ymax = y75)) + geom_smooth(stat="identity")
    @test length(drawn(band)) >= 2
    @test plot_will_render(band)
    @test_throws ArgumentError draw_ggplot(ggplot(df, @aes(x, y0)) + geom_boxplot(stat="identity"))

    # every statistic with some geoms
    waves = DataFrame([(x=x, y=y, z=sin(x) + y) for x in 0:0.5:3 for y in 0:0.5:3])
    for p in (bill + stat_density(geom="line"), bill + stat_density(@aes(fill = species), geom="area", alpha=0.5), bill + stat_ecdf(geom="point"),
        both + stat_sum(geom="point"), both + stat_sum(@aes(label = after_stat(n)), geom="text"), both + stat_quantile(geom="line"),
        ggplot(penguins, @aes(sample = body_mass_g)) + stat_qq(geom="line") + stat_qq_line(geom="line", color="red"),
        both + stat_bin_2d(@aes(label = after_stat(count)), geom="text", bins=4), both + stat_bin_hex(geom="point", bins=5),
        both + stat_bin_2d(geom="tile", bins=4), mass + stat_ydensity(geom="point"),
        ggplot(waves, @aes(x, y, z = z)) + stat_contour(geom="point"), both + stat_density_2d(geom="polygon", alpha=0.2),
        both + stat_density_2d(@aes(color = species), geom="line"), bill + stat_bin(geom="line") + facet_wrap(:species), bill + geom_area(stat="bin"))
        @test plot_will_render(p)
    end
    @test_throws "no stat" draw_ggplot(bill + geom_point(stat="nonsense"))
    @test_throws "aesthetic y" draw_ggplot(bill + geom_line(stat="smooth"))
    @test_throws "no geom" stat_bin(geom="nonsense")
end
