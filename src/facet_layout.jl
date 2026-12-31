# where panels, strips and axes are when there are facets

"""
Internal function. The size of the grid of `facet_wrap` with `n` panels. It is close to a square if neither number is given, and wider
than it is high.
"""
function wrap_size(n, rows, cols)
    if isnothing(rows) && isnothing(cols)
        cols = n <= 3 ? n : n <= 6 ? cld(n, 2) : n <= 12 ? cld(n, 3) : ceil(Int, n / ceil(sqrt(n)))
        n > 12 && (cols = ceil(Int, sqrt(n)))
        rows = cld(n, cols)
    end
    isnothing(rows) && (rows = cld(n, cols))
    isnothing(cols) && (cols = cld(n, rows))
    rows * cols < n && throw(ArgumentError("Settings for nrow and ncol do not allow enough space to plot all facets (required: $n, available: $(rows * cols))"))
    return rows, cols
end

# "h" and "v" are filled from the top left, or the bottom left (h) and the top right (v) if `as_table` is false
function wrap_direction(dir, as_table)
    dir = lowercase(string(dir))
    dir == "h" && return as_table ? "lt" : "lb"
    dir == "v" && return as_table ? "tl" : "tr"
    dir in ("lt", "tl", "lb", "bl", "rt", "tr", "rb", "br") && return dir
    throw(ArgumentError("dir should be \"h\", \"v\", or a corner and direction such as \"lt\" or \"br\", not \"$dir\""))
end

# the positions of n panels
function wrap_positions(n, f::FacetOptions)
    byrow = first(f.dir) in "lr"
    rows, cols = byrow || !(isnothing(f.nrow) && isnothing(f.ncol)) ? wrap_size(n, f.nrow, f.ncol) : reverse(wrap_size(n, nothing, nothing))
    return map(1:n) do i
        r, c = byrow ? (cld(i, cols), mod1(i, cols)) : (mod1(i, rows), cld(i, rows))
        'b' in f.dir && (r = rows + 1 - r)
        'r' in f.dir && (c = cols + 1 - c)
        (r, c)
    end
end

# whether two panels have the same x-axis (i = 1) or y-axis (i = 2)
function same_axis(f::FacetOptions, i, p, q)
    (i == 1 ? f.free_x : f.free_y) || return true
    return p == q || !f.wrap && p[3-i] == q[3-i]
end
same_axis(::Nothing, _...) = true

"""
Internal function. The positions of panels, and the text of the strips next to them as `(row, column, side) => text`.
"""
function position_facets(names, f::FacetOptions)
    strips = Dict{Tuple,Any}()
    sides = Dict("top" => Makie.Top(), "bottom" => Makie.Bottom(), "left" => Makie.Left(), "right" => Makie.Right())
    text(side, values_) = strip_text(f.labeller, side, getfield(f, side), values_)
    if f.wrap
        positions = Dict{Any,Tuple}(zip(names, wrap_positions(length(names), f)))
        for (name, p) in positions
            (f.labels == :all || f.labels == :top && p[1] == 1) && (strips[(p..., sides[f.strip_position])] = text(:cols, name[2]))
        end
        return positions, strips
    end
    row_names, col_names = unique(first.(names)), unique(last.(names))
    f.as_table || reverse!(row_names)
    positions = Dict{Any,Tuple}((r, c) => (i, j) for (i, r) in enumerate(row_names) for (j, c) in enumerate(col_names))
    f.labels == :none && return positions, strips
    if !isempty(f.cols)
        top = f.labels in (:topleft, :topright, :all)
        for (j, c) in enumerate(col_names)
            strips[(top ? 1 : length(row_names), j, sides[top ? "top" : "bottom"])] = text(:cols, c)
        end
    end
    if !isempty(f.rows)
        right = f.labels in (:topright, :bottomright, :all)
        for (i, r) in enumerate(row_names)
            strips[(i, right ? length(col_names) : 1, sides[right ? "right" : "left"])] = text(:rows, r)
        end
    end
    return positions, strips
end

# moves what is drawn along one axis. Shapes move with their center
function shift_layer(l::LayerSpec, i, move)
    function shift(p::Makie.Polygon)
        by = move(sum(extrema(q -> q[i], p.exterior)) / 2)
        add(q) = typeof(q)(ntuple(j -> j == i ? q[j] + by : q[j], 2))
        return Makie.Polygon(add.(p.exterior), [add.(r) for r in p.interiors])
    end
    shift(r::Rect2) = (by = move(minimum(r)[i] + widths(r)[i] / 2); Rect2(i == 1 ? r.origin .+ (by, 0) : r.origin .+ (0, by), r.widths))
    shift(x::Real) = x + move(x)
    shift(x) = x
    args = copy(l.args)
    if length(args) == 1 && args[1] isa AbstractVector && !(eltype(args[1]) <: Number)
        shapes = args[1]
        args[1] = eltype(shapes) <: Point2 ? shift(Makie.Polygon(Point2f.(shapes))).exterior : shift.(shapes)
    else
        for (k, axis) in zip(eachindex(args), argument_axes(l))
            axis == i && args[k] isa Union{Real,AbstractVector{<:Real}} && (args[k] = shift.(args[k]))
        end
    end
    return LayerSpec(l.visual, args, l.kwargs)
end

# the categories that a layer has something at
function used_categories(l::LayerSpec, i, n)
    at = Float64[]
    middle(p::Makie.Polygon) = sum(extrema(q -> q[i], p.exterior)) / 2
    middle(r::Rect2) = minimum(r)[i] + widths(r)[i] / 2
    if length(l.args) == 1 && l.args[1] isa AbstractVector && !(eltype(l.args[1]) <: Number)
        shapes = l.args[1]
        isempty(shapes) || append!(at, eltype(shapes) <: Point2 ? [middle(Makie.Polygon(Point2f.(shapes)))] : middle.(shapes))
    else
        for (a, axis) in zip(l.args, argument_axes(l))
            axis == i && a isa Union{Real,AbstractVector{<:Real}} && append!(at, a isa Real ? [a] : a)
        end
    end
    return Int[k for k in unique(round.(Int, filter(isfinite, at))) if 1 <= k <= n]
end

"""
Internal function. The options of the axis of every panel, for the drawn axes. Panels with free axes only have their own categories, for
which their layers are changed.
"""
function panel_axes!(layers, positions, f::FacetOptions, opt, panel_limits)
    options = Dict{Any,Dict{Symbol,Any}}(p => Dict{Symbol,Any}() for p in positions)
    lengths = Dict{Tuple,Float64}()
    limits = Dict{Any,Vector{Any}}(p => Any[get(opt, :limits, (nothing, nothing))...] for p in positions)
    for (i, prefix) in enumerate((:x, :y))
        axis(s) = Symbol(prefix, s)
        free = i == 1 ? f.free_x : f.free_y
        given = get(opt, axis(:ticks), nothing)
        base = given isa ArrangedTicks ? given.ticks : given
        categories = base isa Tuple && last(base) isa AbstractVector && !(eltype(last(base)) <: Number) && eltype(first(base)) <: Integer
        scale = get(opt, axis(:scale), identity)
        for group in unique([[q for q in positions if same_axis(f, i, p, q)] for p in positions])
            free || break
            if categories && isnothing(limits[group[1]][i]) && isempty(panel_limits)
                n = maximum(first(base); init=0)
                used = sort!(unique(reduce(vcat, [used_categories(l, i, n) for p in group for l in layers[p]]; init=Int[])))
                if !isempty(used) && length(used) < n
                    # the categories that are left move to 1, 2, ...
                    move(x) = (k = argmin(j -> abs(j - x), used); findfirst(==(k), used) - k)
                    foreach(p -> layers[p] = [shift_layer(l, i, move) for l in layers[p]], group)
                    keep = findall(in(used), first(base))
                    ticks = ([findfirst(==(k), used) for k in first(base)[keep]], last(base)[keep])
                    for p in group
                        options[p][axis(:ticks)] = given isa ArrangedTicks ? ArrangedTicks(ticks, given.vertical, given.n_dodge, given.check_overlap) : ticks
                    end
                end
            end
            data = reduce(vcat, [spec_ranges(l)[i] for p in group for l in layers[p]]; init=Float64[])
            categories && !isempty(data) && append!(data, (minimum(data) > 0.6 ? 0.6 : minimum(data), ceil(maximum(data) - 0.5) + 0.4))
            shown = haskey(panel_limits, group[1]) ? panel_limits[group[1]][i] :
                    panel_range(data, limits[group[1]][i], scale; margin=get(opt, axis(:autolimitmargin), (0.05, 0.05)))
            f_, _ = scale_functions(Dict(:scales => Dict(:x => scale)), :x)
            for p in group
                lengths[(p, i)] = abs(f_(shown[2]) - f_(shown[1]))
                (i == 1 ? f.space_x : f.space_y) && (limits[p][i] = shown)
            end
        end
    end
    for p in positions
        if haskey(panel_limits, p)
            options[p][:limits] = panel_limits[p]
        elseif any(!isnothing, limits[p])
            options[p][:limits] = Tuple(limits[p])
        end
    end

    # axes are only drawn at the edges, where there is no other panel next to it
    for (i, prefix) in enumerate((:x, :y)), p in positions
        far = get(opt, Symbol(prefix, :axisposition), nothing) in (:top, :right)
        steps = i == 1 ? (far ? -1 : 1, 0) : (0, far ? 1 : -1)
        beyond = [q for q in positions if (q .- p) .* abs.(steps) == q .- p && sum((q .- p) .* steps) > 0]
        inner = !isempty(beyond) && same_axis(f, i, p, beyond[1])
        # the panels of a wrap have the axis of the one next to them only if it is there
        inner || continue
        everywhere(v) = v == "all" || v == "all_" * string(prefix)
        if !everywhere(f.axes)
            for s in (:ticksvisible, :ticklabelsvisible, :minorticksvisible)
                options[p][Symbol(prefix, s)] = false
            end
        elseif !everywhere(f.axis_labels)
            options[p][Symbol(prefix, :ticklabelsvisible)] = false
        end
    end
    return options, lengths
end

"""
Internal function. Places panels and strips in a grid. Strips are next to the panel, or on the other side of an axis.
"""
function facet_grid_layout(axes, strips, insets, f::FacetOptions, opt, lengths, look, links, page_look)
    nrow, ncol = maximum(p -> p[1], keys(axes)), maximum(p -> p[2], keys(axes))
    x_side = get(opt, :xaxisposition, :bottom) == :top ? Makie.Top() : Makie.Bottom()
    y_side = get(opt, :yaxisposition, :left) == :right ? Makie.Right() : Makie.Left()
    outside(side) = side in (x_side, y_side)
    has(k, n, side) = outside(side) && any(s -> s[k] == n && s[3] == side, keys(strips))

    # the cells of panels, with cells for strips between them
    function cells(n, k, before, after, free)
        at, sizes, gaps = zeros(Int, n), Any[], Any[]
        small, large = Makie.Fixed(3), Makie.Fixed(get(page_look, k == 1 ? :panel_spacing_y : :panel_spacing_x, 8))
        for i in 1:n
            has(k, i, before) && (push!(sizes, Makie.Auto()); push!(gaps, small))
            at[i] = length(sizes) + 1
            size = free ? maximum(get(lengths, (p, 3 - k), 0.0) for p in keys(axes) if p[k] == i; init=0.0) : 1.0
            push!(sizes, Makie.Auto(1.0 * (size > 0 ? size : 1.0)))
            has(k, i, after) && (push!(gaps, small); push!(sizes, Makie.Auto()))
            i < n && push!(gaps, large)
        end
        return at, sizes, gaps
    end
    row, rowsizes, rowgaps = cells(nrow, 1, Makie.Top(), Makie.Bottom(), f.space_y)
    col, colsizes, colgaps = cells(ncol, 2, Makie.Left(), Makie.Right(), f.space_x)

    place(p) = (row[p[1]], col[p[2]], p[3:end]...)
    content = Any[place(p) => axis for (p, axis) in sort!(collect(axes); by=first)]
    for ((i, j, side), text) in sort!(collect(strips); by=s -> (s[1][1], s[1][2]))
        next = side == Makie.Top() ? (-1, 0) : side == Makie.Bottom() ? (1, 0) : side == Makie.Left() ? (0, -1) : (0, 1)
        where_ = outside(side) ? place((i, j)) .+ next : place((i, j, side))
        rotation = side == Makie.Left() ? π / 2 : side == Makie.Right() ? 3π / 2 : 0.0
        name = side == Makie.Top() ? :strip_top : side == Makie.Bottom() ? :strip_bottom : side == Makie.Left() ? :strip_left : :strip_right
        box, label = get(page_look, name, (Dict{Symbol,Any}(), Dict{Symbol,Any}()))
        get(box, :visible, true) && push!(content, where_ => Makie.SpecApi.Box(; merge(Dict{Symbol,Any}(:color => :gray85, :strokevisible => false), box)...))
        get(label, :visible, true) || continue
        push!(content, where_ => Makie.SpecApi.Label(; merge(Dict{Symbol,Any}(:text => text, :padding => (5, 5, 5, 5), :rotation => rotation, :color => :gray10,
            :fontsize => look(:xticklabelsize, 14), (rotation == 0 ? :tellwidth : :tellheight) => false), label)...))
    end
    append!(content, [place(p) => c for (p, c) in insets])
    return Makie.SpecApi.GridLayout([content...]; rowsizes=[rowsizes...], colsizes=[colsizes...], (isempty(rowgaps) ? (;) : (; rowgaps=[rowgaps...]))...,
        (isempty(colgaps) ? (;) : (; colgaps=[colgaps...]))..., links...)
end

# the groups of axes that are the same
function axis_links(axes, positions, f::FacetOptions)
    groups(i) = [[a for (a, q) in zip(axes, positions) if same_axis(f, i, p, q)] for p in unique(q -> !((i == 1 ? f.free_x : f.free_y)) ? 0 : f.wrap ? q : q[3-i], positions)]
    return (; xaxislinks=groups(1), yaxislinks=groups(2))
end

# the titles of axes are written once for all panels
function with_axis_titles(panels, titles, opt, look, links)
    content = Any[(2, 2) => panels]
    for (i, prefix) in enumerate((:x, :y))
        text = get(titles, Symbol(prefix, :label), "")
        (text == "" || !look(Symbol(prefix, :labelvisible), true)) && continue
        far = get(opt, Symbol(prefix, :axisposition), nothing) in (:top, :right)
        place = i == 1 ? (far ? 1 : 3, 2) : (2, far ? 3 : 1)
        push!(content, place => Makie.SpecApi.Label(; text=text, rotation=i == 1 ? 0.0 : look(:ylabelrotation, π / 2) isa Real ? Float64(look(:ylabelrotation, π / 2)) : π / 2,
            fontsize=look(Symbol(prefix, :labelsize), 14), color=look(Symbol(prefix, :labelcolor), :black),
            font=look(Symbol(prefix, :labelfont), :regular), (i == 1 ? (; tellwidth=false) : (; tellheight=false))...))
    end
    length(content) == 1 && return panels
    # empty rows and columns are left out
    rows, cols = (sort!(unique(p.first[k] for p in content)) for k in 1:2)
    content = [(findfirst(==(p[1]), rows), findfirst(==(p[2]), cols)) => c for (p, c) in content]
    sort!(content; by=c -> !(c[2] === panels))
    return Makie.SpecApi.GridLayout([content...]; (length(rows) > 1 ? (; rowgaps=fill(Makie.Fixed(5), length(rows) - 1)) : (;))...,
        (length(cols) > 1 ? (; colgaps=fill(Makie.Fixed(5), length(cols) - 1)) : (;))..., links...)
end

# issue 255
@testitem "the layout of facets" setup=[TidierPlotsSetup] begin
    F = TidierPlots
    @test F.wrap_size.(1:13, nothing, nothing) == [(1, 1), (1, 2), (1, 3), (2, 2), (2, 3), (2, 3), (3, 3), (3, 3), (3, 3), (3, 4), (3, 4), (3, 4), (4, 4)]
    at(; k...) = F.wrap_positions(3, facet_wrap(:x; ncol=2, k...))
    @test at() == [(1, 1), (1, 2), (2, 1)] == at(dir="lt")
    @test at(dir="v") == [(1, 1), (2, 1), (1, 2)]
    @test at(as_table=false) == [(2, 1), (2, 2), (1, 1)]
    @test at(dir="rt") == [(1, 2), (1, 1), (2, 2)]
    @test at(dir="br") == [(2, 2), (1, 2), (2, 1)]
    @test_throws ArgumentError facet_wrap(:x, dir="x")

    function blocks(x, type)
        x isa Makie.BlockSpec && return x.type == type ? [x] : []
        return reduce(vcat, [blocks(c[2], type) for c in x.content]; init=[])
    end
    p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()
    axes_(f) = blocks(F.as_GridLayout(p + f), :Axis)
    texts(f) = [b.kwargs[:text] for b in blocks(F.as_GridLayout(p + f), :Label)]
    shown(f, s) = count(a -> get(a.kwargs, s, true), axes_(f))

    # titles are written once, and axes are at the edges
    @test count(==("bill_length_mm"), texts(facet_wrap(:species))) == 1
    @test shown(facet_wrap(:species, ncol=2), :xticksvisible) == 2 && shown(facet_wrap(:species, ncol=2), :yticksvisible) == 2
    @test shown(facet_grid(:sex, :species), :xticklabelsvisible) == 3 && shown(facet_grid(:sex, :species), :yticklabelsvisible) == 2
    @test shown(facet_wrap(:species, scales="free_x"), :yticklabelsvisible) == 1 && shown(facet_wrap(:species, scales="free"), :yticklabelsvisible) == 3
    @test shown(facet_grid(:sex, :species, axes="all_x"), :xticklabelsvisible) == 6
    all_ = facet_grid(:sex, :species, axes="all", axis_labels="margins")
    @test shown(all_, :xticksvisible) == 6 && shown(all_, :xticklabelsvisible) == 3
    @test_throws ArgumentError facet_wrap(:species, axes="nope")

    # free axes of a grid are shared by a column
    free = axes_(facet_grid(:sex, :species, scales="free"))
    @test length(free) == 6
    links = F.as_GridLayout(p + facet_grid(:sex, :species, scales="free"))
    @test length.(links.xaxislinks) == [2, 2, 2] && length.(links.yaxislinks) == [3, 3]

    # only the categories in a panel
    df = DataFrame(g=["a", "b", "c", "d"], v=1:4, h=["u", "v", "v", "v"])
    bars = ggplot(df, @aes(g, v)) + geom_col()
    panels = blocks(F.as_GridLayout(bars + facet_grid(cols=:h, scales="free_x", space="free_x")), :Axis)
    @test [a.kwargs[:xticks] for a in panels] == [([1], ["a"]), ([1, 2, 3], ["b", "c", "d"])]
    @test panels[2].plots[1].args[1] == [1, 2, 3]
    grid = F.as_GridLayout(bars + facet_grid(cols=:h, scales="free_x", space="free_x"))
    sizes = grid.content[1][2].colsizes
    @test sizes[2].ratio > 2 * sizes[1].ratio
    for g in (geom_tile(@aes(fill = v)), geom_boxplot(), geom_text(@aes(label = h)), geom_errorbar(@aes(ymin = 0, ymax = v), width=0.3))
        @test plot_will_render(ggplot(df, @aes(g, v)) + g + facet_wrap(:h, scales="free"))
        @test plot_will_render(ggplot(df, @aes(g, v)) + g + facet_wrap(:h, scales="free") + coord_flip())
    end

    # margins
    totals = F.facet_names(F.prepare_facets(p + facet_grid(:sex, :species, margins=true)))
    @test length(totals) == 12 && last(totals) == (("(all)",), ("(all)",))
    nested = F.facet_names(F.prepare_facets(p + facet_grid(rows=[:sex, :species], margins="species")))
    @test (("male", "(all)"), ()) in nested && !((("(all)", "(all)"), ()) in nested)
    counts = ggplot(df, @aes(g)) + geom_bar() + facet_grid(cols=:h, margins=true)
    @test length(blocks(F.as_GridLayout(counts), :Axis)[3].plots[1].args[1]) == 4
    @test_throws ArgumentError draw_ggplot(p + facet_grid(:sex, :species, margins="nope"))

    # unused levels, and combinations that don't exist
    df.c = categorical(df.h, levels=["u", "v", "w"])
    names_(f) = length(F.facet_names(F.prepare_facets(ggplot(df, @aes(g, v)) + geom_col() + f)))
    @test names_(facet_wrap(:c)) == 2 && names_(facet_wrap(:c, drop=false)) == 3
    @test names_(facet_wrap([:c, :g])) == 4 && names_(facet_wrap([:c, :g], drop=false)) == 12

    for side in ("top", "bottom", "left", "right"), extra in (scale_x_continuous(), scale_x_continuous(position="top"))
        @test plot_will_render(p + facet_wrap(:species, strip_position=side) + extra)
    end
    for s in ("x", "y", "both")
        @test plot_will_render(p + facet_grid(:sex, :species, switch=s, as_table=false))
    end
    @test_throws ArgumentError facet_wrap(:species, strip_position="nope")
    @test plot_images_equal(p + facet_wrap(:species) + facet_null(), p)
    @test plot_will_render(p + facet_wrap(:species, scales="free", space="free_x"))
    @test plot_will_render(p + facet_wrap(:species) + coord_polar())
    @test plot_will_render(p + facet_wrap(:species) + annotate("rect", xmin=-Inf, xmax=40, ymin=-Inf, ymax=Inf, alpha=0.2))
end
