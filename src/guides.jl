# how a scale is explained: the kind of guide, and its options
struct Guide
    kind::Symbol
    options::Dict{Symbol,Any}
end

const _guide_kinds = Dict("legend" => :legend, "colorbar" => :colorbar, "colourbar" => :colorbar, "bins" => :bins,
    "colorsteps" => :colorsteps, "coloursteps" => :colorsteps, "none" => :none, "auto" => :auto)

guide_kind(::Nothing) = :none
guide_kind(g::Guide) = g.kind
guide_kind(g::Bool) = g ? :auto : :none
guide_kind(g) = get(_guide_kinds, string(g)) do
    throw(ArgumentError("\"$g\" is not a guide. Use one of $(join(repr.(sort(collect(keys(_guide_kinds)))), ", "))"))
end

# the entries of `legend_options` for a guide
function guide_entry(g)
    entry = Dict{Symbol,Any}(:guide => guide_kind(g))
    g isa Guide || return entry
    entry[:guide_options] = g.options
    haskey(g.options, :title) && (entry[:name] = g.options[:title])
    return entry
end

function make_guide(kind; position=nothing, direction=nothing, kwargs...)
    options = Dict{Symbol,Any}(k => v for (k, v) in kwargs if !(v isa _NotGiven))
    isnothing(position) || (options[:position] = legend_place(position))
    isnothing(direction) || (options[:direction] = Symbol(direction))
    get(options, :direction, :vertical) in (:vertical, :horizontal) ||
        throw(ArgumentError("direction should be \"vertical\" or \"horizontal\""))
    return Guide(kind, options)
end

struct _NotGiven end
const _not_given = _NotGiven()

legend_place(p::Tuple) = p
function legend_place(p)
    p = Symbol(p)
    p == :inside && return (0.98, 0.98)
    p in (:top, :bottom, :left, :right, :none) ||
        throw(ArgumentError("The position of a legend should be \"top\", \"bottom\", \"left\", \"right\", \"inside\" or \"none\", not \"$p\""))
    return p
end

"""
    guide_legend(; title, position, direction, nrow, ncol, reverse = false, order = 0, override_aes)
    guide_bins(; ...)

A legend with a key for each category, or for a few of the numbers of a continuous scale. `guide_bins` has a key for
each bin.

# Arguments

- `title`: the title of the legend. `nothing` removes it
- `position`: "right", "left", "top", "bottom", "inside", or a tuple with a place inside the plot, such as `(0.9, 0.1)`
- `direction`: "vertical" or "horizontal"
- `nrow`, `ncol`: the number of rows or columns of keys
- `reverse`: whether the order of the keys is reversed
- `order`: legends with a low number come first. Zero stands for the end
- `override_aes`: a NamedTuple or `Dict` with aesthetics of the keys, such as `(alpha = 1, size = 20)`

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point(alpha = 0.2)
p + guides(color = guide_legend(override_aes = (alpha = 1,), position = "top"))
p + scale_color_discrete(guide = guide_legend(title = "Kind", reverse = true))
```
"""
guide_legend(; title=_not_given, position=nothing, direction=nothing, nrow=_not_given, ncol=_not_given,
    reverse=false, order=0, override_aes=_not_given) =
    make_guide(:legend; title, position, direction, nrow, ncol, reverse, order, override_aes)
guide_bins(; title=_not_given, position=nothing, direction=nothing, nrow=_not_given, ncol=_not_given,
    reverse=false, order=0, override_aes=_not_given) =
    make_guide(:bins; title, position, direction, nrow, ncol, reverse, order, override_aes)

"""
    guide_colorbar(; title, position, direction, nbin = 64, reverse = false, order = 0)
    guide_colorsteps(; ...)

A bar with the colors of a continuous scale. `guide_colorsteps` shows bins that each have one color. They are also called
`guide_colourbar` and `guide_coloursteps`. `nbin` is the number of colors in the bar. See [`guide_legend`](@ref) for the
other arguments.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = body_mass_g)) + geom_point()
p + guides(color = guide_colorbar(position = "bottom", title = "Mass"))
p + guides(color = guide_colorsteps())
```
"""
guide_colorbar(; title=_not_given, position=nothing, direction=nothing, nbin=_not_given, reverse=false, order=0) =
    make_guide(:colorbar; title, position, direction, nbin, reverse, order)
guide_colorsteps(; title=_not_given, position=nothing, direction=nothing, reverse=false, order=0) =
    make_guide(:colorsteps; title, position, direction, reverse, order)
const guide_colourbar = guide_colorbar
const guide_coloursteps = guide_colorsteps

"""
    guide_none()

No guide, the same as `"none"`.
"""
guide_none() = Guide(:none, Dict{Symbol,Any}())

"""
    guide_custom(block; position, order = 0)

Show something else next to the legends. `block` is a block from `Makie.SpecApi`, such as `Label` or `Legend`. The name
that it has in [`guides`](@ref) can be anything.

# Examples

```julia
penguins = penguins_data();
import Makie.SpecApi as S
ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point() +
    guides(note = guide_custom(S.Label(text = "Adult penguins")))
```
"""
guide_custom(block; position=nothing, order=0) = make_guide(:custom; block, position, order)

# aesthetics can be called by their names in ggplot2 or Makie
const _guide_names = merge(_scale_names, Dict(k => k for k in (:marker, :linestyle, :markersize, :strokecolor,
    :text_color, :background_color, :z)))

"""
    guides(; x, y, color, fill, shape, linetype, size, linewidth, alpha)
    guides(plot::GGPlot; ...)

Choose how scales are explained: with a "legend", a "colorbar", "bins", "colorsteps", or "none" of these. Functions such as
[`guide_legend`](@ref) and [`guide_colorbar`](@ref) have more options. `x` and `y` have axes instead, which are "axis",
`"axis_logticks"`, `"none"` or a [`guide_axis`](@ref).

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species, size = body_mass_g)) + geom_point()
p + guides(size = "none")
p + guides(color = guide_legend(position = "top"), size = guide_legend(title = "Mass (g)"))
```
"""
function guides(; kwargs...)
    legend, opt = Dict{Symbol,Any}(), Dict{Symbol,Any}()
    for (k, v) in kwargs
        if k in (:x, :y)
            merge!(opt, axis_guide_options(k, v))
        elseif k in (:theta, :r)
            opt[Symbol(:_, k, :_guide)] = to_axis_guide(v)
        elseif v isa Guide && v.kind == :custom
            legend[k] = guide_entry(v)
        else
            haskey(_guide_names, k) || throw(ArgumentError("There is no scale for $k."))
            legend[_guide_names[k]] = guide_entry(v)
        end
    end
    return AxisOptions(opt, Dict(), legend)
end

guides(plot::GGPlot; kwargs...) = plot + guides(; kwargs...)

# issue 251
@testitem "guides" setup=[TidierPlotsSetup] begin
    grid(p) = TidierPlots.as_GridLayout(p)
    find_block(x, type) = x isa Makie.BlockSpec ? (x.type == type ? [x] : []) :
                          reduce(vcat, [find_block(c[2], type) for c in x.content]; init=[])
    legends(p) = find_block(grid(p), :Legend)
    bars(p) = find_block(grid(p), :Colorbar)
    labels(p) = [e.label[] for g in only(legends(p)).kwargs[:entrygroups] for e in g[2]]
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point(alpha=0.2)
    q = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = body_mass_g)) + geom_point()

    # names from ggplot2
    @test plot_images_equal(p + guides(colour="none"), p + guides(color="none"))
    @test isempty(legends(p + guides(colour="none")))
    @test isempty(legends(p + guides(colour=guide_none())))
    @test_throws ArgumentError guides(color="nope")
    @test_throws ArgumentError guides(nope="none")
    @test_throws ArgumentError guide_legend(position="nope")

    # legends
    @test labels(p + guides(color=guide_legend(reverse=true))) == ["Gentoo", "Chinstrap", "Adelie"]
    @test only(legends(p + guides(color=guide_legend(title="Kind")))).kwargs[:entrygroups][1][1] == "Kind"
    @test only(legends(p + scale_color_discrete(guide=guide_legend(title="Kind")))).kwargs[:entrygroups][1][1] == "Kind"
    key = only(legends(p + guides(color=guide_legend(override_aes=(size=30, shape="square"))))).kwargs[:entrygroups][1][2][1].elements[1]
    @test Makie.to_value(key.attributes[:markersize]) == 30
    @test Makie.to_value(key.attributes[:marker]) == :rect
    @test only(legends(p + guides(color=guide_legend(ncol=2)))).kwargs[:nbanks] == 2
    @test only(legends(p + guides(color=guide_legend(nrow=1)))).kwargs[:nbanks] == 3
    @test only(legends(p + guides(color=guide_legend(position="top")))).kwargs[:orientation] == :horizontal

    # colorbars
    @test only(bars(q + guides(color=guide_colorbar(position="bottom")))).kwargs[:vertical] == false
    @test length(only(bars(q + guides(color=guide_colorbar(nbin=5)))).kwargs[:colormap]) == 5
    up, down = only(bars(q + guides(color=guide_colorbar(nbin=5)))), only(bars(q + guides(color=guide_colorbar(nbin=5, reverse=true))))
    @test down.kwargs[:colormap] == reverse(up.kwargs[:colormap])
    @test down.kwargs[:limits] == .-reverse(up.kwargs[:limits])
    @test length(unique(only(bars(q + guides(color="coloursteps"))).kwargs[:colormap])) == 5
    @test labels(q + guides(color="legend")) == ["3000", "4000", "5000", "6000"]
    @test labels(q + guides(color=guide_bins())) == ["2700 – 3000", "3000 – 4000", "4000 – 5000", "5000 – 6000", "6000 – 6300"]

    # several guides
    both = q + geom_point(@aes(shape = species))
    @test only(legends(both + guides(shape=guide_legend(position="left")))) isa Makie.BlockSpec
    first_part(p) = grid(p).content[2][2].content[1][2].type
    @test first_part(both) == :Legend
    @test first_part(both + guides(color=guide_colorbar(order=1))) == :Colorbar
    note = p + guides(note=guide_custom(Makie.SpecApi.Label(text="Hello")))
    @test only(find_block(grid(note), :Label)).kwargs[:text] == "Hello"
    for g in (guides(shape=guide_legend(position="left"), color=guide_colorbar(position="bottom", reverse=true)),
        guides(shape=guide_legend(position="inside")), guides(color=guide_colorbar(position=(0.1, 0.1))),
        guides(shape=guide_legend(direction="horizontal", position="top", nrow=2)), guides(color="bins"))
        @test plot_will_render(both + g)
    end
    @test plot_will_render(note)
end
