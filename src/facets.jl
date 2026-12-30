# a variable that facets are made of: its name in labels, and the column (or columns and a function) that it comes from
struct FacetVar
    name::String
    mapping::Pair
end
FacetVar(column::Symbol) = FacetVar(string(column), column => identity)
# the column of a variable, after `prepare_facets` has calculated the ones that are functions of columns
facet_column(v::FacetVar) = first(v.mapping)

"""
    vars(columns...; name = column, ...)
    @vars(columns...)

The variables of facets, for [`facet_wrap`](@ref) and [`facet_grid`](@ref). Like the arguments of [`aes`](@ref) and [`@aes`](@ref), these are
columns, or functions of columns.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()

p + facet_wrap(vars(:species, :sex))
p + facet_wrap(@vars(species, heavy = body_mass_g > 4000))
```
"""
function vars(args...; kwargs...)
    given = aes(args...; kwargs...)
    return vcat(FacetVar[FacetVar(aes_title(m, "value"), m) for m in given.positional], FacetVar[FacetVar(string(k), given.named[k]) for (k, _) in kwargs])
end

function facet_vars(mapping::Aesthetics, order=keys(mapping.named))
    return vcat(FacetVar[FacetVar(aes_title(m, "value"), m) for m in mapping.positional], FacetVar[FacetVar(string(k), mapping.named[k]) for k in order])
end

@doc (@doc vars)
macro vars(exprs...)
    order = [e.args[1] for e in exprs if Meta.isexpr(e, (:(=), :kw))]
    return esc(:(TidierPlots.facet_vars(TidierPlots.@aes($(exprs...)), $order)))
end

# everything that can be used as facets
facet_vars(::Nothing) = FacetVar[]
facet_vars(v::FacetVar) = [v]
facet_vars(column::Union{Symbol,AbstractString}) = [FacetVar(Symbol(column))]
facet_vars(mapping::Pair) = vars(mapping)
facet_vars(several::Union{Tuple,AbstractVector}) = reduce(vcat, facet_vars.(several); init=FacetVar[])
facet_vars(x) = throw(ArgumentError("Facets should be columns, vars(...) or a formula, not a $(typeof(x))"))
facet_vars(f::GLM.StatsModels.FormulaTerm) = [formula_vars(f.lhs); formula_vars(f.rhs)]
formula_vars(t::GLM.StatsModels.Term) = facet_vars(t.sym)
# numbers stand for no variable, such as in 0 ~ x
formula_vars(::Union{GLM.StatsModels.ConstantTerm,GLM.StatsModels.InterceptTerm}) = FacetVar[]
formula_vars(terms::Tuple) = reduce(vcat, formula_vars.(terms); init=FacetVar[])
formula_vars(t) = throw(ArgumentError("$t can't be used in the formula of facets. Use @vars for functions of columns."))

function free_scales(scales)
    string(scales) in ("fixed", "free", "free_x", "free_y") ||
        throw(ArgumentError("scales should be \"fixed\", \"free\", \"free_x\" or \"free_y\", not \"$scales\""))
    return string(scales) in ("free", "free_x"), string(scales) in ("free", "free_y")
end

"""
    facet_grid(rows = nothing, cols = nothing; scales = "fixed", switch = nothing)
    facet_grid(rows ~ cols; ...)

`facet_grid()` forms a matrix of panels defined by row and column faceting variables. It is most useful when you have two discrete
variables, and all combinations of the variables exist in the data. If you have only one variable with many levels, try
[`facet_wrap`](@ref).

# Arguments

- `rows`, `cols`: the variables of the rows and the columns: a column, several in a vector or [`vars`](@ref), or a formula for both such
  as `@formula(year ~ drv)`. Use a zero in formulas for a side without variables: `@formula(0 ~ drv)`
- `scales`: are the scales the same in all panels ("fixed", the default) or "free", "free_x", "free_y"?
- `switch`: move the labels from their default "top and right". Options: "x", "y", "both"
- `labeller`: how the labels are written: [`label_value`](@ref) (default), [`label_both`](@ref), [`label_context`](@ref),
  [`label_wrap_gen`](@ref), a `Dict`, a function, or [`labeller`](@ref) to use a different one for each variable

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()

p + facet_grid(rows = :sex, cols = :species)
p + facet_grid(@formula(sex ~ species))
p + facet_grid(vars(:species, :sex), :island)
```
"""
function facet_grid(args...; rows=nothing, cols=nothing, scales="fixed", switch=nothing, labels=:topright, labeller=label_value, kwargs...)
    check_facet_options("facet_grid", kwargs)
    length(args) > 2 && throw(ArgumentError("Too many arguments to facet_grid"))
    if length(args) == 1 && args[1] isa GLM.StatsModels.FormulaTerm
        rows, cols = formula_vars(args[1].lhs), formula_vars(args[1].rhs)
    else
        length(args) >= 1 && (rows = args[1])
        length(args) == 2 && (cols = args[2])
    end
    rows, cols = facet_vars(rows), facet_vars(cols)
    isempty(rows) && isempty(cols) && throw(ArgumentError("facet_grid needs variables for the rows or the columns"))
    isnothing(switch) || (labels = get(Dict("x" => :topleft, "y" => :bottomright, "both" => :bottomleft, "none" => :topright), string(switch)) do
        throw(ArgumentError("switch should be \"x\", \"y\" or \"both\", not \"$switch\""))
    end)
    free_x, free_y = free_scales(scales)
    return FacetOptions(; rows, cols, free_x, free_y, labels=Symbol(labels), labeller)
end

function check_facet_options(name, kwargs)
    isempty(kwargs) || throw(ArgumentError("$name has no argument $(join(keys(kwargs), ", "))"))
end

"""
    facet_wrap(facets; nrow = nothing, ncol = nothing, scales = "fixed")

`facet_wrap()` makes a panel for every value of a variable, or every combination of several variables, and places them in rows.

# Arguments

- `facets`: a column, several in a vector or [`vars`](@ref), or a formula such as `@formula(0 ~ cyl + drv)`
- `nrow`, `ncol`: the number of rows and columns
- `scales`: are the scales the same in all panels ("fixed", the default) or "free", "free_x", "free_y"?
- `labeller`: how the labels are written: [`label_value`](@ref) (default), [`label_both`](@ref), [`label_context`](@ref),
  [`label_wrap_gen`](@ref), a `Dict`, a function, or [`labeller`](@ref) to use a different one for each variable

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()

p + facet_wrap(:species)
p + facet_wrap([:species, :sex])
p + facet_wrap(@vars(heavy = body_mass_g > 4000), scales = "free")
```
"""
function facet_wrap(args...; facets=nothing, nrow=nothing, ncol=isnothing(nrow) ? 3 : nothing, scales="fixed", labels=:all, labeller=label_value, kwargs...)
    check_facet_options("facet_wrap", kwargs)
    length(args) > 1 && throw(ArgumentError("Too many arguments to facet_wrap. Use vars(...) or a vector for several variables."))
    wrap = facet_vars(isempty(args) ? facets : args[1])
    isempty(wrap) && throw(ArgumentError("Specify facet variable with 'facets' keyword argument or as the only positional argument (i.e. facet_wrap(:colname))"))
    free_x, free_y = free_scales(scales)
    return FacetOptions(; wrap=true, cols=wrap, nrow, ncol, free_x, free_y, labels=Symbol(labels), labeller)
end

facet_wrap(plot::GGPlot, args...; kwargs...) = plot + facet_wrap(args...; kwargs...)
facet_grid(plot::GGPlot, args...; kwargs...) = plot + facet_grid(args...; kwargs...)

facet_variables(f::FacetOptions) = [f.rows; f.cols]
facet_columns(f::FacetOptions) = Symbol[facet_column(v) for v in facet_variables(f)]

_facet_label(x) = x isa AbstractFloat && isinteger(x) ? string(Int(x)) : string(x)

"""
Internal function. Adds a column to the data of all layers for the facets that are functions of columns, and checks that all variables
are found.
"""
function prepare_facets(plot::GGPlot)
    f = plot.facet_options
    isnothing(f) && return plot
    data, geoms = plot.data, copy(plot.geoms)
    function add(df, name, mapping)
        isnothing(df) || !issubset(source_columns(mapping), propertynames(df)) && return df
        isnothing(df) && return df
        df = copy(df; copycols=false)
        df[!, name] = nrow(df) == 0 ? String[] : evaluate_aes(mapping, df)
        return df
    end
    prepared = Dict(:rows => FacetVar[], :cols => FacetVar[])
    for side in (:rows, :cols), (i, v) in enumerate(getfield(f, side))
        column = Symbol("__facet_", side, i)
        simple = first(v.mapping) isa Symbol && last(v.mapping) === identity
        if !simple
            data = add(data, column, v.mapping)
            geoms = [Geom(g.aes, g.args, g.required_aes, g.special_aes, add(g.data, column, v.mapping), g.visual, g.axis_options, g.pre_function,
                g.post_function, g.grouping_aes) for g in geoms]
        else
            column = first(v.mapping)
        end
        any(d -> !isnothing(d) && hasproperty(d, column), [[g.data for g in geoms]; [data]]) ||
            throw(ArgumentError("Facet variable $(join(source_columns(v.mapping), ", ")) was not found in the data."))
        push!(prepared[side], FacetVar(v.name, column => identity))
    end
    options = FacetOptions(; (name => getfield(f, name) for name in fieldnames(FacetOptions))..., prepared...)
    return GGPlot(geoms, plot.default_aes, data, plot.axis_options, plot.theme, options)
end

# the combinations of variables that exist, in order. Each is a tuple of labels
function facet_levels(vars::Vector, sources)
    isempty(vars) && return [()]
    columns = facet_column.(vars)
    levels_ = map(columns) do c
        found = Any[]
        for d in sources
            hasproperty(d, c) || continue
            v = d[!, c]
            # levels of categorical data keep their order, and unused ones are dropped
            used = v isa CategoricalArray ? [l for l in levels(v) if l in Set(skipmissing(unwrap.(v)))] : sort(unique(skipmissing(v)))
            append!(found, _facet_label.(used))
            any(ismissing, v) && push!(found, "missing")
        end
        unique(found)
    end
    rows = Set{Any}()
    for d in sources
        issubset(columns, propertynames(d)) && union!(rows, Tuple.(eachrow(DataFrame([c => _facet_label.(d[!, c]) for c in columns]))))
    end
    isempty(rows) && (rows = Set(vec(collect(Iterators.product(levels_...)))))
    order = [Dict(l => i for (i, l) in enumerate(ls)) for ls in levels_]
    return sort!(collect(rows); by=r -> Tuple(order[i][x] for (i, x) in enumerate(r)))
end

"""
Internal function. The names of all panels as `(rows, cols)`, two tuples with a value for each variable. The variables of
`facet_wrap` are in `cols`.
"""
function facet_names(plot::GGPlot)
    f = plot.facet_options
    sources = [d for d in vcat([g.data for g in plot.geoms], [plot.data]) if !isnothing(d) && nrow(d) > 0]
    return [(r, c) for r in facet_levels(f.rows, sources) for c in facet_levels(f.cols, sources)]
end

"""
Internal function. The panels that the rows of `df` are in: a vector of names, and the rows of `df` for each of them. A layer without
some of the variables is repeated in every panel that it matches.
"""
function facet_rows(df::DataFrame, f::FacetOptions, names)
    nr = length(f.rows)
    columns = facet_columns(f)
    values_ = [hasproperty(df, c) ? _facet_label.(df[!, c]) : nothing for c in columns]
    if !any(isnothing, values_)
        keys_ = [(Tuple(v[i] for v in values_[1:nr]), Tuple(v[i] for v in values_[nr+1:end])) for i in 1:nrow(df)]
        return Any[keys_...], collect(1:nrow(df))
    end
    panel, rows = Any[], Int[]
    for name in names
        wanted = (name[1]..., name[2]...)
        keep = [i for i in 1:nrow(df) if all(isnothing(v) || v[i] == w for (v, w) in zip(values_, wanted))]
        append!(rows, keep)
        append!(panel, fill(name, length(keep)))
    end
    return panel, rows
end

function strip_blocks(place, text; rotation=0.0)
    return place => Makie.SpecApi.Label(text=text, padding=(8, 10, 8, 10), rotation=rotation), place => Makie.SpecApi.Box()
end

"""
Internal function. The size of the grid of `facet_wrap` with `n` panels.
"""
function wrap_size(n, rows, cols)
    isnothing(rows) && isnothing(cols) && throw(ArgumentError("No constraints set for facet layout."))
    isnothing(rows) && (rows = cld(n, cols))
    isnothing(cols) && (cols = cld(n, rows))
    rows * cols < n && throw(ArgumentError("Settings for nrow and ncol do not allow enough space to plot all facets (required: $n, available: $(rows * cols))"))
    return rows, cols
end

"""
Internal function. Given the names of panels, returns their positions, and the boxes and labels of the strips.
"""
function position_facets(names, f::FacetOptions)
    boxes, labels = Dict{Tuple,Any}(), Dict{Tuple,Any}()
    function add(place, side, values_, rotation=0.0)
        label, box = strip_blocks(place, strip_text(f.labeller, side, getfield(f, side), values_); rotation)
        push!(labels, label)
        push!(boxes, box)
    end
    if f.wrap
        rows, cols = wrap_size(length(names), f.nrow, f.ncol)
        positions = Dict{Any,Tuple}(name => (cld(i, cols), mod1(i, cols)) for (i, name) in enumerate(names))
        for (name, p) in positions
            (f.labels == :all || f.labels == :top && p[1] == 1) && add((p..., Makie.Top()), :cols, name[2])
        end
        return positions, boxes, labels
    end
    row_names, col_names = unique(first.(names)), unique(last.(names))
    positions = Dict{Any,Tuple}((r, c) => (i, j) for (i, r) in enumerate(row_names) for (j, c) in enumerate(col_names))
    if !isempty(f.cols) && f.labels != :none
        top = f.labels in (:topleft, :topright)
        for (j, c) in enumerate(col_names)
            add((top ? 1 : length(row_names), j, top ? Makie.Top() : Makie.Bottom()), :cols, c)
        end
    end
    if !isempty(f.rows) && f.labels != :none
        right = f.labels in (:topright, :bottomright)
        for (i, r) in enumerate(row_names)
            add((i, right ? length(col_names) : 1, right ? Makie.Right() : Makie.Left()), :rows, r, right ? 3π / 2 : π / 2)
        end
    end
    return positions, boxes, labels
end

@testitem "Facets" setup=[TidierPlotsSetup] begin
    t1 = ggplot(penguins) +
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
        facet_wrap(:species)

    t2 = ggplot(penguins) +
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
        facet_wrap(facets=:species)

    @test plot_images_equal(t1, t2)

    @test_nowarn @chain ggplot(penguins) begin
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm))
        facet_wrap(facets=:species)
    end

    @test_nowarn @chain ggplot(penguins) begin
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm))
        facet_grid(rows=:species, cols=:sex)
    end

    @test_throws ArgumentError ggplot(penguins) +
                               geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
                               facet_wrap(:species, :sex)

    fg = facet_grid(rows=:col1, cols=:col2)

    @test TidierPlots.facet_columns(fg) == [:col1, :col2]
    @test only(facet_grid(:col1).rows).name == "col1"

    fg = facet_grid(rows=:col1, cols=:col2, scales="free_x")
    @test fg.free_x
    @test !fg.free_y

    fg = facet_grid(rows=:col1, cols=:col2, scales="free_y")
    @test fg.free_y
    @test !fg.free_x

    fg = facet_grid(rows=:col1, cols=:col2, scales="free")
    @test fg.free_x
    @test fg.free_y

    fw = facet_wrap(:col1, scales="free_x")
    @test fw.free_x
    @test !fw.free_y

    fw = facet_wrap(:col1, scales="free_y")
    @test fw.free_y
    @test !fw.free_x

    fw = facet_wrap(:col1, scales="free")
    @test fw.free_x
    @test fw.free_y

    names_ = [((), ("a",)), ((), ("b",))]
    position(; k...) = TidierPlots.position_facets(names_, facet_wrap(:x; k...))
    p, b, l = position()
    @test p[names_[1]] == (1, 1)
    @test p[names_[2]] == (1, 2)
    @test haskey(b, (1, 2, Top())) && haskey(b, (1, 1, Top()))
    @test haskey(l, (1, 2, Top())) && haskey(l, (1, 1, Top()))
    @test_throws ArgumentError TidierPlots.wrap_size(2, nothing, nothing)
    @test_throws ArgumentError position(nrow=1, ncol=1)
    p, b, l = position(nrow=2, ncol=1, labels=:top)
    @test p[names_[2]] == (2, 1)
    @test length(l) == 1
    @test isempty(position(nrow=2, labels=:none)[3])
    @test TidierPlots.wrap_size(7, 4, nothing) == (4, 2)

    # test that non-numeric automatic limit scaling is working with facets

    t1 = ggplot(penguins) +
        geom_bar(aes(x=:sex)) +
        facet_wrap(:sex)

    t2 = ggplot(penguins) +
        geom_bar(aes(x=:sex)) +
        facet_wrap(facets = :sex)

    @test plot_images_equal(t1, t2)

    # free_x and free_y

    t1 = ggplot(penguins) +
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
        facet_wrap(:species, scales="free_x")

    t2 = ggplot(penguins) +
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
        facet_wrap(facets=:species, scales="free_x")

    @test plot_images_equal(t1, t2)

    t1 = ggplot(penguins) +
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
        facet_wrap(:species, scales="free_y")

    t2 = ggplot(penguins) +
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
        facet_wrap(facets=:species, scales="free_y")

    @test plot_images_equal(t1, t2)

    t1 = ggplot(penguins) +
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
        facet_wrap(:species, scales="free")

    t2 = ggplot(penguins) +
        geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm)) +
        facet_wrap(facets=:species, scales="free")

    @test plot_images_equal(t1, t2)

    fg = ggplot(penguins) +
        geom_point(@aes(x = bill_length_mm, y = bill_depth_mm)) +
        facet_grid(rows = :sex, cols = :species, labels = :topright)

    @test plot_will_render(fg)

    grid = [((r,), (c,)) for r in ("a", "c") for c in ("b", "d")]
    p, b, l = TidierPlots.position_facets(grid, facet_grid(:x, :y))
    @test [p[g] for g in grid] == [(1, 1), (1, 2), (2, 1), (2, 2)]
    p, b, l = TidierPlots.position_facets(grid, facet_grid(:x, :y, labels=:bottomleft))
    @test l[(2, 1, Makie.Left())].kwargs[:text] == "c"

    tl = facet_grid(rows = :x, cols = :y, switch = "x")
    @test tl.labels == :topleft

    br = facet_grid(rows = :x, cols = :y, switch = "y")
    @test br.labels == :bottomright

    bl = facet_grid(rows = :x, cols = :y, switch = "both")
    @test bl.labels == :bottomleft
end

@testitem "facets of drawn plots" setup=[TidierPlotsSetup] begin
    axes_of(p) = [c for c in (f = draw_ggplot(p, (400, 300)); Makie.update_state_before_display!(f.figure); f.figure.content) if c isa Makie.Axis]
    xlims(p) = unique(round(minimum(a.finallimits[])[1]; digits=3) for a in axes_of(p))
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = sex)) + geom_point()

    # fixed scales are shared, also when there is a title and a legend, or the plot is in a grid
    @test length(xlims(p + facet_wrap(:species) + labs(title="A"))) == 1
    @test length(xlims(p + facet_wrap(:species, scales="free"))) == 3
    @test length(xlims(p + facet_wrap(:species, scales="free_x"))) == 3
    combined = (p + facet_wrap(:species)) + (p + facet_wrap(:species))
    @test length(xlims(combined)) == 1

    # one variable, numbers, and layers without the facet variable
    @test length(axes_of(p + facet_grid(rows=:sex))) == 2
    @test length(axes_of(p + facet_grid(cols=:species))) == 3
    @test length(axes_of(p + facet_grid(rows=:sex, cols=:species))) == 6
    numbers = DataFrame(x=1:4, y=1:4, year=[2020, 2019, 2020, 2021])
    q = ggplot(numbers, aes(x=:x, y=:y)) + geom_point() + facet_wrap(:year)
    @test [only(n[2]) for n in TidierPlots.facet_names(q)] == ["2019", "2020", "2021"]
    background = p + geom_point(select(penguins, Not(:species)), color="gray") + facet_wrap(:species)
    @test all(length(a.scene.plots) >= 2 for a in axes_of(background))
    @test plot_will_render(p + geom_hline(yintercept=17) + facet_wrap(:species))
    @test plot_will_render(ggplot(penguins, @aes(x = species, fill = species)) + geom_bar() + facet_wrap(:island))
    @test_throws ArgumentError draw_ggplot(p + facet_wrap(:nope))
end

# issue 253
@testitem "facets with several variables" setup=[TidierPlotsSetup] begin
    df = DataFrame(x=1:6, y=1:6, a=["u", "u", "v", "v", "v", "u"], b=[1, 2, 1, 1, 1, 1], c=categorical(["hi", "lo", "hi", "lo", "lo", "hi"], levels=["none", "lo", "hi"]))
    p = ggplot(df, @aes(x, y)) + geom_point()
    names_(f) = TidierPlots.facet_names(TidierPlots.prepare_facets(p + f))
    strips(f) = [c[2].kwargs[:text] for c in TidierPlots.as_GridLayout(p + f).content if c[2].type == :Label]
    # only combinations that exist
    @test last.(names_(facet_wrap([:a, :b]))) == [("u", "1"), ("u", "2"), ("v", "1")]
    for f in (facet_wrap(("a", :b)), facet_wrap(vars(:a, :b)), facet_wrap(@vars(a, b)), facet_wrap(@formula(0 ~ a + b)), facet_wrap(vars(:a, second=:b)))
        @test names_(f) == names_(facet_wrap([:a, :b]))
        @test plot_will_render(p + f)
    end
    @test sort(strips(facet_wrap([:a, :b]))) == ["u\n1", "u\n2", "v\n1"]
    # levels in order, without the ones that are not used
    @test last.(names_(facet_wrap(:c))) == [("lo",), ("hi",)]

    grid = names_(facet_grid(vars(:a, :b), :c))
    @test length(grid) == 6 && first(grid) == (("u", "1"), ("lo",))
    @test names_(facet_grid(rows=[:a, :b], cols=:c)) == grid == names_(facet_grid(@formula(a + b ~ c)))
    @test names_(facet_grid(@formula(0 ~ c))) == [((), ("lo",)), ((), ("hi",))]
    @test_throws ArgumentError facet_grid()
    @test_throws ArgumentError facet_grid(:a, :b, :c)
    @test_throws ArgumentError facet_wrap(:a, scales="nope")
    @test_throws ArgumentError facet_wrap(:a, nope=1)
    @test_throws ArgumentError facet_wrap(@formula(0 ~ a & b))

    # functions of columns
    @test last.(names_(facet_wrap(@vars(x > 3)))) == [("false",), ("true",)]
    @test [v.name for v in @vars(a, big = x > 3)] == ["a", "big"]
    @test last.(names_(facet_wrap(vars(big=:x => (v -> v .> 3))))) == [("false",), ("true",)]
    @test_throws ArgumentError draw_ggplot(p + facet_wrap(@vars(nope > 3)))

    # layers with only some of the variables are in all panels that they match
    lines = DataFrame(at=[2, 5], a=["u", "v"])
    q = p + geom_vline(lines, aes(xintercept=:at), inherit_aes=false) + facet_grid(:b, :a)
    count_lines(content) = [count(s -> s.type == :VLines, c[2].plots) for c in sort(content; by=c -> string(c[1])) if c[2].type == :Axis]
    @test count_lines(TidierPlots.as_GridLayout(q).content) == [1, 1, 1, 1]
    @test plot_will_render(p + geom_smooth(method="lm") + facet_wrap(@vars(x > 3)))
    @test plot_will_render(ggplot(df, @aes(a)) + geom_bar(stat="count") + facet_grid(@vars(x > 3), :c))
end
