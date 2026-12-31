# a statistic that gets the data of all facets at once
struct WholeLayer <: Function
    f::Any
end
(w::WholeLayer)(args...) = w.f(args...)

# the columns that have one value in these rows, and the group
function row_constants(df, rows, without=[:x, :y, :z, :weight])
    cols = setdiff(propertynames(df), without)
    return Dict{Symbol,Any}(c => df[rows[1], c] for c in cols if all(i -> isequal(df[i, c], df[rows[1], c]), rows))
end

"""
Internal function. The levels of contours: `breaks` (numbers, or a function of the range), `bins` or `binwidth`.
"""
function contour_levels(range, args_dict; bands=false)
    breaks = pop!(args_dict, :breaks, pop!(args_dict, :levels, nothing))
    bins, binwidth = pop!(args_dict, :bins, nothing), pop!(args_dict, :binwidth, nothing)
    lo, hi = Float64.(range)
    breaks isa Integer && ((bins, breaks) = (breaks, nothing))
    breaks isa Function && (breaks = breaks((lo, hi)))
    isnothing(breaks) || return sort(Float64.(collect(breaks)))
    lo < hi || return [lo]
    if !isnothing(binwidth)
        binwidth > 0 || throw(ArgumentError("binwidth should be larger than zero."))
        at = floor(lo / binwidth + 1e-9):ceil(hi / binwidth - 1e-9)
        return collect(at) .* binwidth
    elseif !isnothing(bins)
        return collect(Base.range(lo, hi; length=Int(bins) + 1))
    end
    at = round_breaks(lo, hi, 10)
    # bands have to cover all of the data
    step = length(at) > 1 ? at[2] - at[1] : hi - lo
    bands && at[1] > lo && pushfirst!(at, round(at[1] - step; sigdigits=12))
    bands && at[end] < hi && push!(at, round(at[end] + step; sigdigits=12))
    return at
end

# z as a matrix with a row for every y, as Isoband expects
function surface(x, y, z)
    xs, ys = sort(unique(x)), sort(unique(y))
    length(xs) > 1 && length(ys) > 1 && length(xs) * length(ys) < 10 * length(z) + 100 ||
        throw(ArgumentError("Contours need a value of z for every point of a grid of x and y. For the contours of the density of points, use geom_density_2d."))
    column, row = Dict(v => i for (i, v) in enumerate(xs)), Dict(v => i for (i, v) in enumerate(ys))
    m = fill(NaN, length(ys), length(xs))
    for (a, b, c) in zip(x, y, z)
        ismissing(c) || (m[row[b], column[a]] = c)
    end
    return Float64.(xs), Float64.(ys), m
end

# the lines of all contours of surfaces, which are tuples of columns that stay the same, x, y and z
function contour_lines(surfaces, levels)
    out, highest = DataFrame[], maximum(abs, levels)
    for (constants, x, y, z) in surfaces, (level, line) in zip(levels, Makie.Isoband.isolines(x, y, z, levels))
        for piece in unique(line.id)
            at = findall(==(piece), line.id)
            d = copy(constants)
            d[:group] = string(d[:group], "\x1f", level, "\x1f", piece)
            push!(out, DataFrame(merge(d, Dict{Symbol,Any}(:x => line.x[at], :y => line.y[at], :level => level,
                :nlevel => level / highest, :piece => Int(piece)))))
        end
    end
    isempty(out) && (@warn "There are no contours: no level is inside of the range of z."; return DataFrame(x=Float64[], y=Float64[], group=String[], level=Float64[]))
    return reduce(vcat, out)
end

function contour_bands(surfaces, levels)
    length(levels) > 1 || (levels = [levels[1], nextfloat(levels[1])])
    lows, highs = levels[1:end-1], levels[2:end]
    # the highest value is in the last band
    inside = [highs[1:end-1]; nextfloat(highs[end])]
    show_level(v) = replace(string(round(v; sigdigits=4)), r"\.0$" => "")
    names_ = ["($(show_level(a)), $(show_level(b))]" for (a, b) in zip(lows, highs)]
    out = DataFrame[]
    for (constants, x, y, z) in surfaces, (i, band) in enumerate(Makie.Isoband.isobands(x, y, z, lows, inside))
        isempty(band.id) && continue
        shapes = [Makie.Polygon(rings[1], rings[2:end]) for rings in Makie._group_polys(Point2f.(band.x, band.y), band.id)]
        d = copy(constants)
        d[:group] = string(d[:group], "\x1f", i)
        push!(out, DataFrame(merge(d, Dict{Symbol,Any}(:points => shapes, :band => i, :level_low => lows[i], :level_high => highs[i],
            :level_mid => (lows[i] + highs[i]) / 2, :nlevel => highs[i] / maximum(abs, highs)))))
    end
    isempty(out) && return DataFrame(points=Makie.Polygon[], group=String[])
    out = reduce(vcat, out)
    used = sort(unique(out.band))
    out.level = CategoricalArray(names_[out.band]; levels=unique(names_[used]), ordered=true)
    # bands are drawn from the lowest to the highest
    return select!(sort!(out, :band; alg=Base.Sort.DEFAULT_STABLE), Not(:band))
end

# what contours look like when nothing else is chosen: colors for the levels
function color_by_level!(out, args_dict, names_)
    haskey(args_dict, :palette) && (args_dict[:colormap] = pop!(args_dict, :palette))
    (any(k -> haskey(args_dict, k), names_) || hasproperty(out, :color) || !hasproperty(out, :level)) && return out
    out.color = out.level
    get!(args_dict, :colormap, :viridis)
    args_dict[:calculated_aes] = Dict{Symbol,Pair}(first(names_) => after_stat(:level))
    return out
end

function contours_of(surfaces, range, args_dict; filled)
    levels = contour_levels(range, args_dict; bands=filled)
    if filled
        out = color_by_level!(contour_bands(surfaces, levels), args_dict, (:fill,))
        return ["points"], out
    end
    return ["x", "y"], color_by_level!(contour_lines(surfaces, levels), args_dict, (:color, :colour))
end

surfaces_of(plot_data) = [(rows = parentindices(g)[1]; (row_constants(plot_data, rows), surface(g.x, g.y, g.z)...))
                          for g in groupby(plot_data, intersect([:group, :facet], propertynames(plot_data)))]

compute_surface(filled) = WholeLayer(function (aes_dict, args_dict, required_aes, plot_data)
    z = filter(isfinite, Float64.(collect(skipmissing(plot_data.z))))
    isempty(z) && throw(ArgumentError("There are no values of z."))
    required, out = contours_of(surfaces_of(plot_data), extrema(z), args_dict; filled)
    return (aes_dict, args_dict, required, out)
end)

# issue 221
@testitem "contours of a surface" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    grid = DataFrame([(x=a, y=b, z=a^2 + b^2) for a in -3:0.1:3 for b in -2:0.1:2])
    p = ggplot(grid, @aes(x, y, z = z))

    # circles
    lines = drawn(p + geom_contour(breaks=[1, 2.25]))
    @test length(lines) == 2
    @test all(≈(1; atol=1e-2), hypot.(lines[1].args...))
    @test all(≈(1.5; atol=1e-2), hypot.(lines[2].args...))
    @test length(unique(Makie.to_color(l.kwargs[:color]) for l in lines)) == 2
    @test allequal(Makie.to_color(l.kwargs[:color]) for l in drawn(p + geom_contour(color="red")))

    levels(; kwargs...) = TidierPlots.contour_levels((0, 13), Dict{Symbol,Any}(kwargs...))
    @test levels(bins=2) == [0, 6.5, 13]
    @test levels(binwidth=5) == [0, 5, 10, 15]
    @test levels(breaks=r -> [r[2] / 2]) == [6.5]
    @test levels() == 0:2:12

    # a ring with a hole
    bands = drawn(p + geom_contour_filled(breaks=[1, 2.25]))
    ring = only(only(bands).args[1])
    @test length(ring.interiors) == 1
    all_bands = drawn(p + geom_contour_filled())
    colors = [Makie.to_color(b.kwargs[:color]) for b in all_bands]
    @test RGB(colors[1]) ≈ RGB(ColorSchemes.viridis[1]) atol = 0.01
    @test RGB(colors[end]) ≈ RGB(ColorSchemes.viridis[end]) atol = 0.01
    blues = [Makie.to_color(b.kwargs[:color]) for b in drawn(p + geom_contour_filled() + scale_fill_brewer(palette="Blues"))]
    @test RGB(blues[1]) != RGB(colors[1])
    legend = TidierPlots.as_GridLayout(p + geom_contour_filled()).content[2][2].content[1][2]
    @test legend.kwargs[:entrygroups][1][1] == "level"
    @test length(all_bands) >= 6

    # calculated variables
    thick = drawn(p + geom_contour(@aes(linewidth = after_stat(level)), breaks=[1, 2], color="black"))
    @test thick[1].kwargs[:linewidth] < thick[2].kwargs[:linewidth]
    for g in (geom_contour(@aes(color = after_stat(nlevel)), bins=3), geom_contour_filled(@aes(alpha = after_stat(level_mid)), fill="blue"),
        geom_contour(colormap=:thermal), geom_contour_filled(binwidth=2, color="black", linewidth=1))
        @test plot_will_render(p + g)
        @test plot_will_render(p + g + coord_flip())
    end
    grid.side = ifelse.(grid.x .> 0, "right", "left")
    @test plot_will_render(ggplot(grid, @aes(x, y, z = z)) + geom_contour_filled() + geom_contour(color="white") + facet_wrap(:side))
    @test plot_will_render(p + geom_contour_filled() + scale_fill_brewer(palette="Blues"))

    # z is needed
    @test_throws r"z" drawn(ggplot(grid, @aes(x, y)) + geom_contour())
    @test_throws ArgumentError drawn(ggplot(penguins, @aes(bill_length_mm, bill_depth_mm, z = body_mass_g)) + geom_contour())
end
