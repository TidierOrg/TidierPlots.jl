# the pictures in the keys of legends. They get the options of the key, with the names that Makie uses

_line_key(options, points...) = LineElement(; options..., (isempty(points) ? (;) : (; linepoints=[Point2f(p) for p in points]))...)
_marker_key(options, marker, size=12) = MarkerElement(; merge(Dict{Symbol,Any}(:marker => marker, :markersize => size), options)...)
_drop(options, keys...) = Dict{Symbol,Any}(k => v for (k, v) in options if !(k in keys))

"""
    draw_key_point(; options...)
    draw_key_path, draw_key_rect, draw_key_polygon, draw_key_vline, draw_key_abline, draw_key_timeseries,
    draw_key_smooth, draw_key_linerange, draw_key_pointrange, draw_key_boxplot, draw_key_text, draw_key_blank

What a layer looks like in a legend. Use one of these functions, or its name without `draw_key_`, as the `key_glyph` of a
geom. `key_glyph` can also be your own function, which returns a `LegendElement` of Makie, or a vector of them.

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) +
    geom_line(key_glyph = "timeseries")
```
"""
draw_key_point(; options...) = _marker_key(options, :circle)
draw_key_path(; options...) = _line_key(options)
draw_key_line(; options...) = _line_key(options)
draw_key_rect(; options...) = _marker_key(options, :rect)
draw_key_polygon(; options...) = _marker_key(options, :rect)
draw_key_vline(; options...) = _line_key(options, (0.5, 0), (0.5, 1))
draw_key_abline(; options...) = _line_key(options, (0, 0), (1, 1))
draw_key_timeseries(; options...) = _line_key(options, (0, 0.1), (0.4, 0.7), (0.6, 0.4), (1, 0.9))
draw_key_linerange(; options...) = draw_key_vline(; options...)
draw_key_text(; options...) = _marker_key(_drop(options, :marker), 'a', 16)
draw_key_label(; options...) = draw_key_text(; options...)
draw_key_blank(; options...) = MarkerElement(marker=:circle, markersize=0, color=RGBA(0, 0, 0, 0))
draw_key_pointrange(; options...) = [draw_key_vline(; _drop(options, :marker, :markersize)...), draw_key_point(; options...)]
function draw_key_smooth(; options...)
    band = MarkerElement(marker=:rect, markersize=16, color=RGBA(0.6, 0.6, 0.6, 0.4))
    return [band, _line_key(options)]
end
function draw_key_boxplot(; options...)
    color = get(options, :color, RGB(0, 0, 0))
    line = Dict{Symbol,Any}(:color => get(options, :strokecolor, RGB(0, 0, 0)))
    return [_line_key(line, (0.5, 0), (0.5, 1)),
        PolyElement(color=color, strokecolor=line[:color], strokewidth=1, points=Point2f[(0.1, 0.25), (0.9, 0.25), (0.9, 0.75), (0.1, 0.75)]),
        _line_key(line, (0.1, 0.5), (0.9, 0.5))]
end

const _key_glyphs = Dict{String,Function}("point" => draw_key_point, "path" => draw_key_path, "line" => draw_key_line,
    "rect" => draw_key_rect, "polygon" => draw_key_polygon, "vline" => draw_key_vline, "abline" => draw_key_abline,
    "timeseries" => draw_key_timeseries, "linerange" => draw_key_linerange, "pointrange" => draw_key_pointrange,
    "smooth" => draw_key_smooth, "boxplot" => draw_key_boxplot, "text" => draw_key_text, "label" => draw_key_label,
    "blank" => draw_key_blank)

key_glyph(f) = f
key_glyph(name::Union{AbstractString,Symbol}) = get(_key_glyphs, string(name)) do
    throw(ArgumentError("There is no key glyph \"$name\". Use one of $(join(sort(collect(keys(_key_glyphs))), ", "))"))
end

# lines have a gap where a value is missing
const _gap_geoms = ("geom_line", "geom_path", "geom_step")

# the aesthetics out of `names` that are used, and have columns in this data
own_aes(aes_dict, data, names) = [k for k in names if haskey(aes_dict, k) && all(c -> hasproperty(data, c), source_columns(aes_dict[k]))]

"""
Internal function. Leaves out the rows without a position, and says how many there are unless `na_rm` is true.
"""
function remove_missing(aes_dict, plot_data, geom_name, na_rm)
    geom_name in _gap_geoms && return plot_data
    keep = trues(nrow(plot_data))
    for k in own_aes(aes_dict, plot_data, [_x_positions; _y_positions; :xend; :yend])
        keep .&= .!is_missing.(evaluate_aes(aes_dict[k], plot_data))
    end
    sources = Symbol[c for v in values(aes_dict) for c in source_columns(v) if hasproperty(plot_data, c)]
    # statistics expect columns without a type for missing values
    all(keep) && all(c -> !(Missing <: eltype(plot_data[!, c])), sources) && return plot_data
    plot_data = disallowmissing(plot_data[keep, :], unique(sources); error=false)
    all(keep) && return plot_data
    n = count(!, keep)
    na_rm || @warn "Removed $n row$(n == 1 ? "" : "s") containing missing values ($geom_name). Use na_rm = true to hide this message."
    return plot_data
end

# issue 238
@testitem "legend, glyph and missing values of a layer" setup=[TidierPlotsSetup] begin
    grid(p) = TidierPlots.as_GridLayout(p)
    group(p) = only(grid(p).content[2][2].content[1][2].kwargs[:entrygroups])
    elements(p) = first(group(p)[2]).elements
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species))

    # show_legend
    @test only(elements(p + geom_point() + geom_line(show_legend=false))) isa MarkerElement
    @test length(elements(p + geom_point() + geom_line())) == 2
    @test length(grid(p + geom_point(show_legend=false)).content) == 1
    @test length(grid(p + geom_point(@aes(color = body_mass_g), show_legend=false)).content) == 1

    # key_glyph
    @test only(elements(p + geom_line(key_glyph="point"))) isa MarkerElement
    @test length(elements(p + geom_line(key_glyph=draw_key_pointrange))) == 2
    @test length(elements(p + geom_line(key_glyph=(; o...) -> [LineElement(; o...), MarkerElement(marker=:circle)]))) == 2
    @test_throws ArgumentError draw_ggplot(p + geom_line(key_glyph="nope"))
    for glyph in keys(TidierPlots._key_glyphs)
        @test plot_will_render(p + geom_line(key_glyph=glyph))
    end

    # missing positions
    df = DataFrame(x=[1, 2, 3, 4], y=[1.0, missing, 3, NaN])
    axis(p) = grid(p).content[1][2]
    q = ggplot(df, @aes(x, y))
    @test_logs (:warn, r"Removed 2 rows containing missing values \(geom_point\)") axis(q + geom_point())
    @test_logs axis(q + geom_point(na_rm=true))
    @test axis(q + geom_point(na_rm=true)).plots[1].args == [[1, 3], [1, 3]]
    @test isequal(axis(q + geom_line()).plots[1].args[2], [1, NaN, 3, NaN])
    for g in (geom_line(), geom_path(), geom_step(), geom_col(na_rm=true),
        geom_segment(@aes(xend = x, yend = 0), na_rm=true), geom_area(na_rm=true))
        @test plot_will_render(q + g)
    end
    more = DataFrame(x=1:9, y=[missing; 2:9])
    @test plot_will_render(ggplot(more, @aes(x, y)) + geom_smooth(method="lm", na_rm=true))
    @test plot_will_render(ggplot(df, @aes(x = y)) + geom_histogram(na_rm=true))
end
