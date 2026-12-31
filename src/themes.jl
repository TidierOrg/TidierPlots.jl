# COV_EXCL_START

for theme_name in (:theme_black, :theme_dark, :theme_ggplot2, :theme_light, :theme_minimal)
    @eval begin
        function Makie.$theme_name(plot::GGPlot)
            return plot + $theme_name()
        end
    end
end

# COV_EXCL_STOP

# ---- elements ----------------------------------------------------------------------------

struct ThemeElement
    kind::Symbol # :text, :line, :rect, :geom or :blank
    options::Dict{Symbol,Any}
end

struct Rel
    value::Float64
end

struct Margin
    t::Any
    r::Any
    b::Any
    l::Any
end

function theme_element(kind, options, allowed)
    given = Dict{Symbol,Any}()
    for (k, v) in options
        k = k == :color ? :colour : k
        k in allowed || throw(ArgumentError("element_$kind does not have the argument $k. It has $(join(allowed, ", "))."))
        isnothing(v) || (given[k] = v)
    end
    return ThemeElement(kind, given)
end

"""
    element_text(; family, face, colour, size, hjust, vjust, angle, margin, inherit_blank = false)
    element_line(; colour, linewidth, linetype, inherit_blank = false)
    element_rect(; fill, colour, linewidth, inherit_blank = false)
    element_blank()
    element_geom(; ink, paper, accent, linewidth, borderwidth, linetype, family, fontsize, pointsize, pointshape)

How parts of a plot look, for [`theme`](@ref). `element_blank()` removes them. `color` is another name for `colour`. What is not given is taken from the element that
this one inherits from.

# Arguments

- `family`, `face`: the font, and "plain", "bold", "italic" or "bold.italic"
- `size`, `linewidth`: in pixels, or relative to the usual size with [`rel`](@ref)
- `hjust`, `vjust`: from 0 (left or bottom) to 1 (right or top). Titles of plots are at the closest of the left, middle or right. Titles of axes are
  always in the middle
- `angle`: in degrees
- `margin`: see [`margin`](@ref)
- `fill`, `colour`: color inside, and of text, lines or borders
- `linetype`: for grid lines
- `inherit_blank`: whether the element is blank if one that it inherits from is

The values of `element_geom` can be used in layers with [`from_theme`](@ref). They do not change other layers.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point() + labs(title = "Penguins")
p + theme(
    plot_title = element_text(size = rel(2), face = "bold", hjust = 0),
    panel_background = element_rect(fill = "white", colour = "grey50"),
    panel_grid_major = element_line(colour = "grey80", linetype = "dashed"),
    panel_grid_minor = element_blank())
```
"""
element_text(; kwargs...) = theme_element(:text, kwargs, (:family, :face, :colour, :size, :hjust, :vjust, :angle, :margin, :inherit_blank))
element_line(; kwargs...) = theme_element(:line, kwargs, (:colour, :linewidth, :linetype, :inherit_blank))
element_rect(; kwargs...) = theme_element(:rect, kwargs, (:fill, :colour, :linewidth, :inherit_blank))
element_geom(; kwargs...) = theme_element(:geom, kwargs, Tuple(sort(collect(keys(_geom_theme)))))
element_blank() = ThemeElement(:blank, Dict{Symbol,Any}())

@doc (@doc element_text) element_line
@doc (@doc element_text) element_rect
@doc (@doc element_text) element_blank
@doc (@doc element_text) element_geom

# the labels of a Makie axis only have names for where they are, and no numbers
nearest_side(x::Real, sides) = x < 1 / 3 ? sides[1] : x > 2 / 3 ? sides[3] : sides[2]
nearest_side(x, sides) = Symbol(x) == :middle ? :center : Symbol(x)

"""
    rel(x)

A size relative to the one of the parent in a [`theme`](@ref). `element_text(size = rel(2))` is text that is twice as large.
"""
rel(x::Real) = Rel(x)

"""
    margin(; t = 0, r = 0, b = 0, l = 0)
    margin_auto(t = 0, r = t, b = t, l = r)

The space at the top, right, bottom and left of a part of the plot in pixels, for `plot_margin` and `legend_margin` of a [`theme`](@ref), and the `margin` of
[`element_text`](@ref). For the title and labels of an axis, only the side towards the plot is used.
"""
margin(; t=0, r=0, b=0, l=0) = Margin(t, r, b, l)
margin(t, r=0, b=0, l=0) = Margin(t, r, b, l)
margin_auto(t=0, r=t, b=t, l=r) = Margin(t, r, b, l)

@doc (@doc margin) margin_auto

_padding(m::Margin) = Float32.((m.l, m.r, m.b, m.t)) # the order in Makie
_padding(m::Real) = Float32.((m, m, m, m))
_padding(m) = m

# every part of a theme: its kind, and the one it inherits from
const _theme_tree = let tree = Dict{Symbol,Tuple{Symbol,Union{Nothing,Symbol}}}(
        :line => (:line, nothing), :rect => (:rect, nothing), :text => (:text, nothing), :title => (:text, :text), :geom => (:geom, nothing),
        :axis_title => (:text, :title), :axis_text => (:text, :text), :axis_ticks => (:line, :line), :axis_line => (:line, :line),
        :axis_ticks_length => (:value, nothing), :axis_minor_ticks_length => (:value, nothing),
        :legend_background => (:rect, :rect), :legend_key => (:rect, :rect), :legend_frame => (:rect, :rect), :legend_ticks => (:line, :line),
        :legend_text => (:text, :text), :legend_title => (:text, :title),
        :panel_background => (:rect, :rect), :panel_border => (:rect, :rect), :panel_grid => (:line, :line),
        :panel_grid_major => (:line, :panel_grid), :panel_grid_minor => (:line, :panel_grid),
        :plot_background => (:rect, :rect), :plot_title => (:text, :title), :plot_subtitle => (:text, :text), :plot_caption => (:text, :text), :plot_tag => (:text, :title),
        :strip_background => (:rect, :rect), :strip_background_x => (:rect, :strip_background), :strip_background_y => (:rect, :strip_background), :strip_text => (:text, :text),
        :panel_spacing => (:value, nothing), :panel_spacing_x => (:value, :panel_spacing), :panel_spacing_y => (:value, :panel_spacing),
        :legend_key_size => (:value, nothing), :legend_key_height => (:value, :legend_key_size), :legend_key_width => (:value, :legend_key_size),
        :legend_key_spacing => (:value, nothing), :legend_key_spacing_x => (:value, :legend_key_spacing), :legend_key_spacing_y => (:value, :legend_key_spacing),
        :legend_spacing => (:value, nothing), :legend_spacing_x => (:value, :legend_spacing), :legend_spacing_y => (:value, :legend_spacing),
        :legend_justification => (:value, nothing))
    for side in (:top, :bottom, :left, :right, :inside)
        tree[Symbol(:legend_justification_, side)] = (:value, :legend_justification)
    end
    for k in (:legend_margin, :legend_ticks_length, :legend_position, :legend_position_inside, :legend_direction, :legend_title_position, :legend_box, :aspect_ratio,
        :panel_widths, :panel_heights, :plot_margin)
        tree[k] = (:value, nothing)
    end
    for part in (:axis_title, :axis_text, :axis_ticks, :axis_line, :axis_ticks_length, :axis_minor_ticks_length, :strip_text), (axis, sides) in ((:x, (:top, :bottom)), (:y, (:left, :right)))
        middle = Symbol(part, :_, axis)
        tree[middle] = (first(tree[part]), part)
        foreach(side -> tree[Symbol(middle, :_, side)] = (first(tree[part]), middle), sides)
    end
    for (axis, sides) in ((:x, (:top, :bottom)), (:y, (:left, :right)))
        tree[Symbol(:panel_grid_major_, axis)] = (:line, :panel_grid_major)
        tree[Symbol(:panel_grid_minor_, axis)] = (:line, :panel_grid_minor)
        foreach(side -> tree[Symbol(:axis_minor_ticks_, axis, :_, side)] = (:line, Symbol(:axis_ticks_, axis, :_, side)), sides)
    end
    for part in (:axis_text, :axis_ticks, :axis_line), axis in (:theta, :r)
        tree[Symbol(part, :_, axis)] = (first(tree[part]), part)
    end
    tree
end

# these are not drawn unless a theme has them, so general lines and rectangles don't turn them on
const _absent_parts = r"^(axis_line|panel_border|legend_frame|plot_background)"

# parts of ggplot2 themes that have no equivalent
const _missing_parts = (:point, :polygon, :spacing, :margins, :legend_key_justification, :legend_axis_line, :legend_text_position, :legend_byrow, :legend_location,
    :legend_box_just, :legend_box_margin, :legend_box_background, :legend_box_spacing, :panel_ontop, :plot_title_position, :plot_caption_position,
    :plot_tag_position, :plot_tag_location, :strip_clip, :strip_placement, :strip_switch_pad_grid, :strip_switch_pad_wrap)

"""
    theme(; name = element, ...)
    theme(plot::GGPlot; ...)

Change parts of a plot that are not data. The names are the ones of ggplot2, with `_` instead of `.`. More specific parts inherit from the general ones: `axis_text_x_bottom` from `axis_text_x`, which
inherits from `axis_text` and `text`.

# Text, with [`element_text`](@ref)

- `text`, `title`: all text, and all titles
- `plot_title`, `plot_subtitle`, `plot_caption`, `plot_tag`
- `axis_title`, `axis_title_x`, `axis_title_y`, `axis_title_x_top`, ...
- `axis_text`: the labels of ticks. Also with `_x`, `_y`, and with `_theta` and `_r` for polar coordinates
- `legend_title`, `legend_text`
- `strip_text`: labels of facets. Also with `_x`, `_y`, `_x_top`, ...

# Lines, with [`element_line`](@ref element_text)

- `line`: all lines
- `axis_line`, `axis_ticks`, and `axis_minor_ticks_x_bottom` or another side
- `panel_grid`, `panel_grid_major`, `panel_grid_minor`, also with `_x` and `_y`
- `legend_ticks`: ticks of color bars

# Rectangles, with [`element_rect`](@ref element_text)

- `rect`: all rectangles
- `plot_background`, `panel_background`, `panel_border`, `strip_background`
- `legend_background`, `legend_key`, and `legend_frame` around color bars

# Sizes in pixels, or [`rel`](@ref)

- `axis_ticks_length`, `axis_minor_ticks_length`, `legend_ticks_length`
- `panel_spacing` between facets, also with `_x` and `_y`. `panel_widths` and `panel_heights` are the size of the panels
- `legend_key_size`, `legend_key_width`, `legend_key_height`, `legend_key_spacing`, `legend_spacing` between legends
- `plot_margin` and `legend_margin`: see [`margin`](@ref)

# Other options

- `aspect_ratio`: the height of a panel divided by its width
- `legend_position`: "right", "left", "top", "bottom", "inside" or "none"
- `legend_position_inside`: a place in the panel, such as `(0.95, 0.05)`
- `legend_direction`, `legend_box`: "horizontal" or "vertical", for keys and for several legends
- `legend_justification`: where a legend is beside the plot: a word such as "top" or "left", or a tuple. Also with `_right`, `_top`, ...
- `legend_title_position`: "top" or "left"
- `geom`: values for [`from_theme`](@ref), with [`element_geom`](@ref element_text)

Attributes of `Makie.Axis` can be used as well, such as `xgridvisible = false`. They have priority.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(body_mass_g, bill_length_mm, color = species)) + geom_point()
p + theme(legend_position = "bottom", axis_text_x = element_text(angle = 90))
p + theme_bw() + theme(legend_position = "inside", legend_position_inside = (0.98, 0.02))
```
"""
function Makie.theme(; kwargs...)
    opt, elements = Dict{Symbol,Any}(), Dict{Symbol,Any}()
    for (k, v) in kwargs
        if k in _missing_parts
            @warn "The part $k of themes does nothing in TidierPlots."
        elseif k == :geom
            v isa ThemeElement && v.kind == :geom || throw(ArgumentError("geom should be an element_geom"))
            opt[:_geom_theme] = v.options
        elseif haskey(_theme_tree, k)
            kind = first(_theme_tree[k])
            kind == :value || isnothing(v) || v isa ThemeElement && v.kind in (kind, :blank) ||
                throw(ArgumentError("$k should be an element_$kind or element_blank()"))
            k == :legend_position && legend_place(v)
            elements[k] = v
        else
            opt[k] = v
        end
    end
    isempty(elements) || (opt[:_theme] = elements)
    return AxisOptions(opt, Dict(), Dict())
end
Makie.theme(plot::GGPlot; kwargs...) = plot + theme(; kwargs...)

merge_element(a::ThemeElement, b::ThemeElement) = a.kind == b.kind ? ThemeElement(b.kind, merge(a.options, b.options)) : b
merge_element(a, b) = b

# ---- complete themes ---------------------------------------------------------------------

Base.:+(a::GGTheme, b::AxisOptions) = GGTheme(a.base, merge_options(a.options, b))
Base.:+(a::Attributes, b::AxisOptions) = GGTheme(a, b)
Base.:+(::GGTheme, b::Union{GGTheme,Attributes}) = as_theme(b)

as_theme(t::GGTheme) = t
as_theme(t::Attributes) = GGTheme(t, AxisOptions(Dict{Symbol,Any}(), Dict(), Dict()))
as_theme(t) = throw(ArgumentError("A theme should be a complete theme such as theme_bw(), not a $(typeof(t))"))

function complete_theme(elements; base_size=14, base_family="", base_line_size=base_size / 14, ink="black", paper="white", accent="#3366FF")
    ink, paper = RGBA{Float64}(Makie.to_color(ink)), RGBA{Float64}(Makie.to_color(paper))
    # a color between the ones of text and paper. Grey 20% is black mixed with a fifth of white
    mixed(share) = RGBA(((1 - share) * getfield(ink, k) + share * getfield(paper, k) for k in (:r, :g, :b))..., 1.0)
    style = (; ink, paper, mixed, line=base_line_size)
    # what all themes share
    shared = theme(
        text=element_text(colour=ink, family=base_family == "" ? nothing : base_family),
        axis_text=element_text(colour=mixed(0.3)), axis_ticks=element_line(colour=mixed(0.2), linewidth=base_line_size),
        strip_text=element_text(colour=mixed(0.1)), plot_background=element_rect(fill=paper),
        geom=element_geom(; ink, paper, accent))
    return as_theme(merge(Attributes(fontsize=base_size), theme_ggplot2())) + merge_options(shared, theme(; elements(style)...))
end

const _theme_docs = """
    theme_gray(; base_size = 14, base_family = "", base_line_size, ink = "black", paper = "white", accent = "#3366FF")
    theme_bw(; ...)
    theme_linedraw(; ...)
    theme_classic(; ...)
    theme_void(; ...)
    theme_test(; ...)

Complete themes from ggplot2, which replace all earlier theme settings of a plot.

- `theme_gray` (or `theme_grey`): grey background and white grid lines, the default
- `theme_bw`: dark on light, with a border
- `theme_linedraw`: only black lines on white
- `theme_classic`: lines for the axes, and no grid
- `theme_void`: only the data, legends, titles and labels of facets
- `theme_test`: `theme_bw` without a grid

`theme_ggplot2`, `theme_light`, `theme_dark`, `theme_minimal` and `theme_black` are complete themes from Makie. They have no arguments, and
`theme_light`, `theme_dark` and `theme_minimal` look different from the ones in ggplot2.

# Arguments

- `base_size`, `base_family`, `base_line_size`: size and font of text, and width of lines
- `ink`, `paper`: the color of text and lines, and of the background. Data keeps its own colors
- `accent`: only for [`from_theme`](@ref)

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(body_mass_g, bill_length_mm, color = species)) + geom_point()
p + theme_bw()
p + theme_classic(base_size = 20)
p + theme_gray(ink = "white", paper = "grey20")
```
"""

for (name, elements) in (
    :theme_gray => :(s -> (panel_background=element_rect(fill=s.mixed(0.92)), panel_grid=element_line(colour=s.paper), panel_grid_minor=element_line(linewidth=rel(0.5)),
        legend_key=element_rect(fill=s.mixed(0.92)), strip_background=element_rect(fill=s.mixed(0.85)))),
    :theme_bw => :(s -> (panel_background=element_rect(fill=s.paper), panel_border=element_rect(colour=s.mixed(0.2), linewidth=s.line),
        panel_grid=element_line(colour=s.mixed(0.92), linewidth=s.line), panel_grid_minor=element_line(linewidth=rel(0.5)),
        legend_key=element_rect(fill=s.paper), strip_background=element_rect(fill=s.mixed(0.85), colour=s.mixed(0.2), linewidth=s.line))),
    :theme_linedraw => :(s -> (panel_background=element_rect(fill=s.paper), panel_border=element_rect(colour=s.ink, linewidth=s.line),
        panel_grid=element_line(colour=s.ink, linewidth=0.3 * s.line), panel_grid_minor=element_line(linewidth=rel(0.5)),
        axis_text=element_text(colour=s.ink), axis_ticks=element_line(colour=s.ink, linewidth=0.5 * s.line),
        legend_key=element_rect(fill=s.paper), strip_background=element_rect(fill=s.ink), strip_text=element_text(colour=s.paper))),
    :theme_classic => :(s -> (panel_background=element_rect(fill=s.paper), panel_border=element_blank(), panel_grid=element_blank(),
        axis_text=element_text(colour=s.ink), axis_line=element_line(colour=s.ink, linewidth=s.line), axis_ticks=element_line(colour=s.ink, linewidth=s.line),
        legend_key=element_rect(fill=s.paper), strip_background=element_rect(fill=s.paper, colour=s.ink, linewidth=2 * s.line))),
    :theme_void => :(s -> (panel_background=element_blank(), panel_border=element_blank(), panel_grid=element_blank(), axis_text=element_blank(), axis_title=element_blank(),
        axis_line=element_blank(), axis_ticks=element_blank(), legend_key=element_blank(), strip_background=element_blank())),
    :theme_test => :(s -> (panel_background=element_rect(fill=s.paper), panel_border=element_rect(colour=s.mixed(0.2), linewidth=s.line), panel_grid=element_blank(),
        legend_key=element_rect(fill=s.paper), strip_background=element_rect(fill=s.mixed(0.85), colour=s.mixed(0.2), linewidth=s.line))))
    @eval $name(; kwargs...) = complete_theme($elements; kwargs...)
    @eval $name(plot::GGPlot; kwargs...) = plot + $name(; kwargs...)
    @eval @doc $_theme_docs $name
end
const theme_grey = theme_gray

const _current_theme = Ref{Any}(nothing)

"""
    get_theme()
    set_theme(new = nothing)
    update_theme(; ...)
    replace_theme(; ...)

The theme that new plots start with. `set_theme` replaces it with a complete theme such as `theme_bw()`, or a complete theme with changes such as
`theme_bw() + theme(...)`. Without an argument, it goes back to the default. `update_theme` changes the arguments of elements, and `replace_theme` replaces whole
elements. These three return the old theme, which can be given to `set_theme` later.

The theme is part of a plot from the time that `ggplot` is called.

# Examples

```julia
old = set_theme(theme_bw());
update_theme(legend_position = "bottom");
penguins = penguins_data();
ggplot(penguins, @aes(body_mass_g, bill_length_mm, color = species)) + geom_point()
set_theme(old);
```
"""
get_theme() = isnothing(_current_theme[]) ? as_theme(theme_ggplot2()) : _current_theme[]
function set_theme(new=nothing)
    old = get_theme()
    _current_theme[] = isnothing(new) ? nothing : as_theme(new)
    return old
end
update_theme(; kwargs...) = set_theme(get_theme() + theme(; kwargs...))
function replace_theme(; kwargs...)
    new, old = theme(; kwargs...), get_theme()
    elements = merge(get(old.options.opt, :_theme, Dict{Symbol,Any}()), get(new.opt, :_theme, Dict{Symbol,Any}()))
    options = merge(old.options.opt, new.opt, Dict{Symbol,Any}(:_theme => elements))
    return set_theme(GGTheme(old.base, AxisOptions(options, Dict(), Dict())))
end

# the names from before ggplot2 4.0
const theme_get, theme_set, theme_update, theme_replace = get_theme, set_theme, update_theme, replace_theme

@doc (@doc get_theme) set_theme
@doc (@doc get_theme) update_theme
@doc (@doc get_theme) replace_theme

"""
    theme_sub_axis(; title, text, ticks, ticks_length, line)
    theme_sub_axis_x(; ...), theme_sub_axis_y, theme_sub_axis_top, theme_sub_axis_bottom, theme_sub_axis_left, theme_sub_axis_right
    theme_sub_legend(; ...)
    theme_sub_panel(; ...)
    theme_sub_plot(; ...)
    theme_sub_strip(; ...)

Shorter ways to write a [`theme`](@ref) with several parts that start or end with the same words. `theme_sub_legend(position = "top", key = element_blank())` is
`theme(legend_position = "top", legend_key = element_blank())`, and `theme_sub_axis_x(text = ...)` is `theme(axis_text_x = ...)`.
"""
theme_sub_axis(; kwargs...) = theme(; (Symbol(:axis_, k) => v for (k, v) in kwargs)...)
for part in (:legend, :panel, :plot, :strip)
    name = Symbol(:theme_sub_, part)
    @eval $name(; kwargs...) = theme(; (Symbol($(string(part, "_")), k) => v for (k, v) in kwargs)...)
    @eval @doc (@doc theme_sub_axis) $name
end
for (name, place) in ((:x, :x), (:y, :y), (:top, :x_top), (:bottom, :x_bottom), (:left, :y_left), (:right, :y_right))
    name = Symbol(:theme_sub_axis_, name)
    @eval $name(; kwargs...) = theme(; (Symbol(:axis_, k, $(string("_", place))) => v for (k, v) in kwargs)...)
    @eval @doc (@doc theme_sub_axis) $name
end

# ---- drawing -----------------------------------------------------------------------------

# the size of text compared to `text`, for the parts that have one
const _text_factors = (r"^axis_text" => 0.8, r"^legend_text" => 0.8, r"^strip_text" => 0.8, r"^plot_title" => 1.2, r"^plot_caption" => 0.8, r"^plot_tag" => 1.2)

"""
Internal function. All options of a part of a theme, together with the ones that it inherits: `nothing` if there are none, `:blank`,
a `Dict`, or the value of parts that are not elements.
"""
function theme_part(elements, name)
    kind = first(_theme_tree[name])
    out, factors, sizes = nothing, Dict(:size => 1.0, :linewidth => 1.0), Dict{Symbol,Any}()
    factor = something((f for (p, f) in _text_factors if occursin(p, string(name)))..., 1.0)
    occursin(r"^axis_minor_ticks_[xy]", string(name)) && kind == :line && !haskey(elements, name) && return nothing
    at = name
    while !isnothing(at)
        e = get(elements, at, nothing)
        general = at in (:line, :rect, :text, :title)
        if general && isnothing(out) && occursin(_absent_parts, string(name)) && !(at == :rect && name == :plot_background)
            return nothing
        elseif isnothing(e)
        elseif kind == :value
            return e
        elseif e.kind == :blank
            (isnothing(out) || get(out, :inherit_blank, false)) && return :blank
        else
            isnothing(out) && (out = Dict{Symbol,Any}())
            for (k, v) in e.options
                if k in (:size, :linewidth)
                    haskey(sizes, k) && continue
                    v isa Rel ? (factors[k] *= v.value) : (sizes[k] = v * factors[k] * (general && k == :size ? factor : 1))
                else
                    get!(out, k, v)
                end
            end
        end
        at = last(_theme_tree[at])
    end
    isnothing(out) && return nothing
    for k in keys(factors)
        haskey(sizes, k) ? (out[k] = sizes[k]) : factors[k] != 1 && (out[k] = Rel(factors[k]))
    end
    return out
end

_absolute(v::Rel, base) = v.value * base
_absolute(v, base) = v

"""
Internal function. Turns the parts of the theme into options for Makie. Returns the options of the axis, of legends and of
colorbars, and a `Dict` with everything else.
"""
function theme_options(elements, base::Attributes, opt, coord)
    axis, legend, bar, page = (Dict{Symbol,Any}() for _ in 1:4)
    isempty(elements) && return axis, legend, bar, page
    part(name) = theme_part(elements, name)
    # what the Makie theme has, which is what relative sizes are relative to
    fontsize = haskey(base, :fontsize) ? Makie.to_value(base.fontsize) : 14
    usual(block, k, default) = haskey(base, block) && haskey(base[block], k) ? Makie.to_value(base[block][k]) : default
    function text!(to, e, prefix; block=:Axis, visible=:visible, face="plain", key=k -> Symbol(prefix, k))
        isnothing(e) && return nothing
        e === :blank && (to[key(visible)] = false; return nothing)
        visible in (:none,) || (to[key(visible)] = true)
        haskey(e, :size) && (to[key(:size)] = _absolute(e[:size], usual(block, key(:size), fontsize)))
        haskey(e, :colour) && (to[key(:color)] = e[:colour])
        (haskey(e, :family) || haskey(e, :face)) && (to[key(:font)] = text_font(get(e, :family, nothing), get(e, :face, face)))
        return e
    end
    alignment(v, names) = v < 0.25 ? names[1] : v > 0.75 ? names[3] : names[2]

    for a in (:x, :y)
        side = get(opt, Symbol(a, :axisposition), a == :x ? :bottom : :left)
        inner = Dict(:bottom => :t, :top => :b, :left => :r, :right => :l)[side]
        # polar axes have their own names
        polar = coord.kind == :polar ? (a == coord.theta ? :theta : :r) : nothing
        function ends(name)
            given = isnothing(polar) || !haskey(_theme_tree, Symbol(name, :_, polar)) ? nothing : get(elements, Symbol(name, :_, polar), nothing)
            isnothing(given) && return part(Symbol(name, :_, a, :_, side))
            return part(Symbol(name, :_, polar))
        end
        e = text!(axis, ends(:axis_title), Symbol(a, :label))
        if !isnothing(e)
            haskey(e, :angle) && (axis[Symbol(a, :labelrotation)] = deg2rad(e[:angle]))
            haskey(e, :margin) && (axis[Symbol(a, :labelpadding)] = getfield(e[:margin], inner))
        end
        e = text!(axis, ends(:axis_text), Symbol(a, :ticklabel); visible=:svisible)
        if !isnothing(e)
            angle = get(e, :angle, nothing)
            if !isnothing(angle)
                merge!(axis, filter(p -> p.first in (Symbol(a, :ticklabelrotation), Symbol(a, :ticklabelalign)), axis_guide_options(a, guide_axis(; angle))))
            end
            if haskey(e, :hjust) || haskey(e, :vjust)
                usually = get(axis, Symbol(a, :ticklabelalign), a == :x ? (:center, side == :bottom ? :top : :bottom) : (side == :left ? :right : :left, :center))
                axis[Symbol(a, :ticklabelalign)] = (nearest_side(get(e, :hjust, usually[1]), (:left, :center, :right)),
                    nearest_side(get(e, :vjust, usually[2]), (:bottom, :center, :top)))
            end
            haskey(e, :margin) && (axis[Symbol(a, :ticklabelpad)] = getfield(e[:margin], inner))
        end
        for (name, tick) in ((ends(:axis_ticks), :tick), (part(Symbol(:axis_minor_ticks_, a, :_, side)), :minortick))
            key(k) = Symbol(a, tick, k)
            isnothing(name) && continue
            axis[key(:svisible)] = name !== :blank
            name === :blank && continue
            haskey(name, :colour) && (axis[key(:color)] = name[:colour])
            haskey(name, :linewidth) && (axis[key(:width)] = _absolute(name[:linewidth], usual(:Axis, key(:width), 1)))
        end
        long = ends(:axis_ticks_length)
        isnothing(long) || (axis[Symbol(a, :ticksize)] = _absolute(long, usual(:Axis, Symbol(a, :ticksize), 5)))
        short = ends(:axis_minor_ticks_length)
        isnothing(short) || (axis[Symbol(a, :minorticksize)] = _absolute(short, get(axis, Symbol(a, :ticksize), usual(:Axis, Symbol(a, :ticksize), 5))))
        for (name, grid) in ((part(Symbol(:panel_grid_major_, a)), :grid), (part(Symbol(:panel_grid_minor_, a)), :minorgrid))
            key(k) = Symbol(a, grid, k)
            isnothing(name) && continue
            axis[key(:visible)] = name !== :blank
            name === :blank && continue
            haskey(name, :colour) && (axis[key(:color)] = name[:colour])
            haskey(name, :linewidth) && (axis[key(:width)] = _absolute(name[:linewidth], usual(:Axis, key(:width), 1)))
            haskey(name, :linetype) && (axis[key(:style)] = to_linestyle(name[:linetype]))
        end
    end

    # the lines around a panel share one width in Makie
    background, border = part(:panel_background), part(:panel_border)
    if background === :blank
        axis[:backgroundcolor] = :transparent
    elseif !isnothing(background)
        haskey(background, :fill) && (axis[:backgroundcolor] = background[:fill])
        isnothing(border) && haskey(background, :colour) && (border = background)
    end
    lines = Pair{Vector{Symbol},Any}[]
    isnothing(border) || push!(lines, [:top, :bottom, :left, :right] => border)
    for (a, default) in ((:x, :bottom), (:y, :left))
        side = get(opt, Symbol(a, :axisposition), default)
        line = part(Symbol(:axis_line_, a, :_, side))
        isnothing(line) || line === :blank && border isa Dict || push!(lines, [side] => line)
    end
    widths = Float64[]
    for (sides, line) in lines, side in sides
        axis[Symbol(side, :spinevisible)] = line !== :blank
        line === :blank && continue
        haskey(line, :colour) && (axis[Symbol(side, :spinecolor)] = line[:colour])
        push!(widths, _absolute(get(line, :linewidth, 1), 1))
    end
    isempty(widths) || (axis[:spinewidth] = maximum(widths))

    # titles
    for (name, prefix, face) in ((:plot_title, :title, "bold"), (:plot_subtitle, :subtitle, "plain"))
        e = text!(axis, part(name), prefix; face)
        isnothing(e) && continue
        haskey(e, :margin) && (axis[Symbol(prefix, :gap)] = e[:margin].b)
        haskey(e, :hjust) && prefix == :title && (axis[:titlealign] = alignment(e[:hjust], (:left, :center, :right)))
    end
    for (name, scale, face) in ((:plot_caption, 0.8, "plain"), (:plot_tag, 1.2, "bold"))
        found = Dict{Symbol,Any}()
        e = part(name)
        e isa Dict && get(e, :size, 0) isa Rel && (e[:size] = e[:size].value * scale * fontsize)
        text!(found, e, ""; face, key=k -> k == :visible ? k : k == :size ? :fontsize : k)
        e isa Dict && haskey(e, :hjust) && (found[:halign] = found[:justification] = alignment(e[:hjust], (:left, :center, :right)))
        page[name] = found
    end

    # legends
    text!(legend, part(:legend_title), :title; block=:Legend, face="bold")
    text!(bar, part(:legend_title), :label; block=:Colorbar)
    text!(legend, part(:legend_text), :label; block=:Legend, visible=:none)
    text!(bar, part(:legend_text), :ticklabel; block=:Colorbar, visible=:svisible)
    if part(:legend_text) === :blank
        delete!(legend, :labelnone)
        legend[:labelcolor], legend[:labelsize] = :transparent, 0
    end
    for (name, fill, colour, width) in ((:legend_background, :backgroundcolor, :framecolor, :framewidth), (:legend_key, :patchcolor, :patchstrokecolor, :patchstrokewidth))
        e = part(name)
        isnothing(e) && continue
        e === :blank && (legend[fill] = :transparent; legend[width] = 0; continue)
        haskey(e, :fill) && (legend[fill] = e[:fill])
        haskey(e, :colour) || continue
        legend[colour] = e[:colour]
        legend[width] = _absolute(get(e, :linewidth, 1), 1)
        name == :legend_background && (legend[:framevisible] = true; legend[:padding] = (6.0f0, 6.0f0, 6.0f0, 6.0f0))
    end
    height, width = part(:legend_key_height), part(:legend_key_width)
    if !isnothing(height) || !isnothing(width)
        w, h = _absolute(something(width, 20), 20), _absolute(something(height, 20), 20)
        legend[:patchsize] = (w, h)
        page[:legend_key] = (isnothing(width) ? nothing : w, isnothing(height) ? nothing : h)
    end
    for (name, k) in ((:legend_key_spacing_x, :colgap), (:legend_key_spacing_y, :rowgap))
        v = part(name)
        isnothing(v) || (legend[k] = _absolute(v, k == :colgap ? 16 : 3))
    end
    v = part(:legend_margin)
    isnothing(v) || (legend[:padding] = _padding(v))
    v = part(:legend_title_position)
    isnothing(v) || (legend[:titleposition] = Symbol(v))
    ticks = part(:legend_ticks)
    ticks === :blank && (bar[:ticksvisible] = false)
    if ticks isa Dict
        haskey(ticks, :colour) && (bar[:tickcolor] = ticks[:colour])
        haskey(ticks, :linewidth) && (bar[:tickwidth] = _absolute(ticks[:linewidth], 1))
    end
    v = part(:legend_ticks_length)
    isnothing(v) || (bar[:ticksize] = _absolute(v, 5))
    frame = part(:legend_frame)
    if !isnothing(frame)
        for side in (:top, :bottom, :left, :right)
            bar[Symbol(side, :spinevisible)] = frame !== :blank
            frame isa Dict && haskey(frame, :colour) && (bar[Symbol(side, :spinecolor)] = frame[:colour])
        end
        frame isa Dict && (bar[:spinewidth] = _absolute(get(frame, :linewidth, 1), 1))
    end

    # strips of facets
    for (side, a) in ((:top, :x), (:bottom, :x), (:left, :y), (:right, :y))
        box, label = Dict{Symbol,Any}(), Dict{Symbol,Any}()
        b, e = part(Symbol(:strip_background_, a)), part(Symbol(:strip_text_, a, :_, side))
        if b === :blank
            box[:visible] = false
        elseif b isa Dict
            haskey(b, :fill) && (box[:color] = b[:fill])
            haskey(b, :colour) && merge!(box, Dict(:strokecolor => b[:colour], :strokewidth => _absolute(get(b, :linewidth, 1), 1), :strokevisible => true))
        end
        e isa Dict && get(e, :size, 0) isa Rel && (e[:size] = e[:size].value * usual(:Axis, :xticklabelsize, fontsize))
        text!(label, e, ""; key=k -> k == :size ? :fontsize : k)
        if e isa Dict
            haskey(e, :angle) && (label[:rotation] = deg2rad(e[:angle]))
            haskey(e, :margin) && (label[:padding] = _padding(e[:margin]))
            haskey(e, :hjust) && a == :x && (label[:halign] = alignment(e[:hjust], (:left, :center, :right)))
            haskey(e, :vjust) && a == :y && (label[:valign] = alignment(e[:vjust], (:bottom, :center, :top)))
        end
        page[Symbol(:strip_, side)] = (box, label)
    end

    for k in (:panel_spacing_x, :panel_spacing_y, :legend_spacing_x, :legend_spacing_y, :legend_direction, :legend_box, :aspect_ratio,
        (Symbol(:legend_justification_, side) for side in (:top, :bottom, :left, :right, :inside))...)
        v = part(k)
        isnothing(v) || (page[k] = _absolute(v, 8))
    end
    isnothing(part(:panel_widths)) || (axis[:width] = part(:panel_widths))
    isnothing(part(:panel_heights)) || (axis[:height] = part(:panel_heights))
    return axis, legend, bar, page
end

# where a legend is beside the plot
function legend_alignment(justification, side)
    side isa Tuple && return isnothing(justification) ? Dict{Symbol,Any}() : throw(ArgumentError("Use legend_position_inside for legends inside of the plot"))
    along = side in (:left, :right) ? :valign : :halign
    isnothing(justification) && return Dict{Symbol,Any}()
    v = justification isa Union{Tuple,AbstractVector} ? justification[along == :halign ? 1 : 2] : justification
    return Dict{Symbol,Any}(along => v isa Real ? v : Symbol(v))
end

# options of the whole figure
function figure_options(plot::GGPlot)
    elements = get(plot.axis_options.opt, :_theme, Dict{Symbol,Any}())
    background, room = theme_part(elements, :plot_background), theme_part(elements, :plot_margin)
    out = Dict{Symbol,Any}()
    background === :blank && (out[:backgroundcolor] = :transparent)
    background isa Dict && haskey(background, :fill) && (out[:backgroundcolor] = background[:fill])
    isnothing(room) || (out[:figure_padding] = _padding(room))
    return out
end
figure_options(grid::GGPlotGrid) = figure_options(first(grid.plots))

@testitem "themes" begin
    invis = TidierPlots.theme(background = :transparent)
    @test invis.opt[:background] == :transparent
end

# issue 258
@testitem "theme elements" setup=[TidierPlotsSetup] begin
    blocks(x, type) = x isa Makie.BlockSpec ? (x.type == type ? [x] : []) : reduce(vcat, [blocks(c[2], type) for c in x.content]; init=[])
    all_blocks(p, type) = blocks(TidierPlots.as_GridLayout(p), type)
    axis(p) = first(all_blocks(p, :Axis)).kwargs
    legend(p) = only(all_blocks(p, :Legend)).kwargs
    p = ggplot(penguins, @aes(body_mass_g, bill_length_mm, color = species)) + geom_point() + labs(title="Title")

    # inheritance
    part(name; kwargs...) = TidierPlots.theme_part(TidierPlots.theme(; kwargs...).opt[:_theme], name)
    @test part(:axis_text_x_bottom; axis_text=element_text(size=10), axis_text_x=element_text(size=rel(2), color="red")) == Dict(:size => 20, :colour => "red")
    @test part(:axis_text_x_bottom; text=element_text(size=10))[:size] == 8
    @test part(:axis_text_x_bottom; axis_text=element_blank(), axis_text_y=element_text(size=3)) == :blank
    @test part(:axis_text_y_left; axis_text=element_blank(), axis_text_y=element_text(size=3)) == Dict(:size => 3)
    @test part(:axis_text_y_left; axis_text=element_blank(), axis_text_y=element_text(size=3, inherit_blank=true)) == :blank
    @test isnothing(part(:axis_line_x_bottom; line=element_line(colour="red")))
    @test isnothing(part(:axis_minor_ticks_x_bottom; axis_ticks=element_line(colour="red")))
    @test part(:axis_line_x_bottom; line=element_line(colour="red"), axis_line=element_line())[:colour] == "red"
    @test axis(p + theme(axis_title=element_text(size=9)) + theme(axis_title=element_text(colour="red")))[:xlabelsize] == 9

    # axes
    q = axis(p + theme(plot_title=element_text(size=rel(2), face="italic", hjust=0), panel_background=element_rect(fill="white", colour="grey50"),
        panel_grid_major=element_line(colour="black", linetype="dashed"), panel_grid_minor_x=element_blank(), axis_text_x=element_text(angle=90),
        axis_ticks_length=10, axis_ticks_y=element_blank(), aspect_ratio=2))
    @test q[:titlesize] == 28 && q[:titlefont] == :italic && q[:titlealign] == :left
    @test q[:backgroundcolor] == "white" && q[:topspinevisible] && q[:leftspinecolor] == "grey50"
    @test q[:xgridcolor] == "black" && q[:ygridstyle] == TidierPlots.to_linestyle("dashed") && !q[:xminorgridvisible]
    @test q[:xticklabelrotation] ≈ pi / 2 && q[:xticklabelalign] == (:right, :center)
    @test q[:xticksize] == 10 && !q[:yticksvisible]
    @test q[:aspect].aspect == 0.5
    # options of Makie, and guides, have priority
    @test axis(p + theme(xlabelsize=3, axis_title=element_text(size=9)))[:xlabelsize] == 3
    @test axis(p + guides(x=guide_axis(angle=45)) + theme(axis_text_x=element_text(angle=90)))[:xticklabelrotation] ≈ pi / 4
    # the axes that are drawn, when they are flipped
    @test axis(p + coord_flip() + theme(axis_title_x=element_text(size=9)))[:xlabelsize] == 9
    @test axis(p + scale_x_continuous(position="top") + theme(axis_title_x_top=element_text(size=9)))[:xlabelsize] == 9

    # legends
    l = legend(p + theme(legend_title=element_text(size=3), legend_text=element_text(colour="red"), legend_key=element_rect(fill="blue"), legend_key_size=30,
        legend_background=element_rect(colour="black"), legend_position="inside", legend_position_inside=(0.95, 0.05)))
    @test l[:titlesize] == 3 && l[:labelcolor] == "red" && l[:patchcolor] == "blue" && l[:patchsize] == (30, 30)
    @test l[:framecolor] == "black" && (l[:halign], l[:valign]) == (0.95, 0.05)
    @test legend(p + theme(legend_direction="horizontal"))[:orientation] == :horizontal
    @test legend(p + theme(legend_justification="top"))[:valign] == :top
    @test isempty(all_blocks(p + theme(legend_position="none"), :Legend))
    bar = only(all_blocks(ggplot(penguins, @aes(body_mass_g, bill_length_mm, color = bill_length_mm)) + geom_point() +
                          theme(legend_ticks=element_blank(), legend_title=element_blank(), legend_key_width=30, legend_frame=element_rect(colour="red")), :Colorbar)).kwargs
    @test !bar[:ticksvisible] && !bar[:labelvisible] && bar[:size] == 30 && bar[:topspinecolor] == "red"

    # facets
    f = p + facet_grid(:sex, :species)
    labels(q) = Dict(b.kwargs[:text] => b.kwargs for b in all_blocks(q, :Label))
    s = labels(f + theme(strip_text=element_text(colour="red"), strip_text_y=element_text(angle=0), plot_title=element_text(size=40)))
    @test s["Adelie"][:color] == "red" && s["male"][:rotation] == 0 && s["Title"][:fontsize] == 40
    @test first(all_blocks(f + theme(strip_background=element_rect(fill="blue")), :Box)).kwargs[:color] == "blue"
    @test isempty(all_blocks(f + theme(strip_background=element_blank()), :Box))
    @test !haskey(labels(f + theme(strip_text=element_blank())), "Adelie")
    @test plot_will_render(f + theme(panel_spacing=50, legend_spacing=3, legend_box="horizontal"))

    # errors
    @test_throws ArgumentError theme(axis_text=element_line())
    @test_throws ArgumentError element_text(fill="red")
    @test_throws ArgumentError theme(legend_position="nope")
    @test_logs (:warn, r"panel_ontop") theme(panel_ontop=true)

    # shorter names
    @test theme_sub_axis_x(text=element_blank()).opt[:_theme] |> keys |> only == :axis_text_x
    @test theme_sub_axis_right(line=element_blank()).opt[:_theme] |> keys |> only == :axis_line_y_right
    @test theme_sub_legend(position="top").opt[:_theme] == Dict(:legend_position => "top")

    # complete themes
    for t in (theme_gray, theme_grey, theme_bw, theme_linedraw, theme_classic, theme_void, theme_test)
        @test plot_will_render(p + t())
        @test plot_will_render(t(f; base_size=20, ink="white", paper="black"))
    end
    @test !axis(p + theme_bw() + theme_void())[:topspinevisible]
    @test !haskey(axis(p + theme(axis_title=element_text(size=9)) + theme_minimal()), :xlabelsize)
    @test axis(p + (theme_bw() + theme(axis_title=element_text(size=9))))[:xlabelsize] == 9
    @test plot_will_render(p + theme_bw() + theme(plot_background=element_rect(fill="grey90"), plot_margin=margin(t=30)) + coord_polar())
    @test TidierPlots.figure_options(p + theme(plot_margin=margin(t=30))) == Dict(:figure_padding => (0, 0, 0, 30))

    # the theme of new plots
    @test theme_set === set_theme && theme_get === get_theme && theme_update === update_theme && theme_replace === replace_theme
    old = set_theme(theme_bw())
    try
        q = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point()
        @test axis(q)[:topspinevisible]
        update_theme(panel_border=element_rect(linewidth=5))
        q = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point()
        @test axis(q)[:spinewidth] == 5 && haskey(axis(q), :topspinecolor)
        replace_theme(panel_border=element_rect(linewidth=6))
        q = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point()
        @test axis(q)[:spinewidth] == 6 && !haskey(axis(q), :topspinecolor)
    finally
        set_theme(old)
    end
    @test !haskey(axis(ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point()), :topspinevisible)
    @test_throws ArgumentError set_theme(theme(axis_text=element_blank()))
    fill = only(all_blocks(ggplot(penguins, @aes(body_mass_g, fill = from_theme(accent))) + geom_histogram() + theme(geom=element_geom(accent="red")), :Axis)).plots[1].kwargs[:color]
    @test RGB(Makie.to_color(fill isa AbstractVector ? first(fill) : fill)) == RGB(1, 0, 0)
end
