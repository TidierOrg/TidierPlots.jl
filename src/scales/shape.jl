# the names used by ggplot2, as Makie markers. Hollow shapes are drawn as characters
const _shape_names = Dict{String,Any}(
    "circle" => :circle, "triangle" => :utriangle, "square" => :rect, "diamond" => :diamond,
    "plus" => :cross, "cross" => :xcross, "asterisk" => '✱', "square cross" => '⊠',
    "circle open" => '○', "triangle open" => '△', "square open" => '□', "diamond open" => '◇',
    "triangle down filled" => :dtriangle)

to_marker(x) = x
to_marker(x::AbstractString) = get(_shape_names, x, Symbol(x))

is_shape(x) = !(x isa AbstractString) || haskey(_shape_names, x) || haskey(Makie.default_marker_map(), Symbol(x))

const _default_shapes = [:circle, :cross, :utriangle, :rect, :pentagon, :hexagon]

const _hollow_shapes = ['○', '△', '□', '◇', :cross, :xcross]

"""
    scale_shape(; solid = true, values, name, breaks, labels, ...)
    scale_shape_binned(; solid = true, breaks, n_breaks = 5, ...)

Choose the shapes of points. `solid = false` uses shapes without a fill. `scale_shape_binned` divides numbers into
bins that each have a shape. `values` is a list of shapes, which can be names from ggplot2 (such as "circle",
"triangle", "square", "diamond", "plus", "cross" and "circle open") or markers from Makie. See
[`scale_shape_manual`](@ref) for the other arguments.
"""
scale_shape = aesthetic_scale_template("shape", "discrete"; known=[:values, :solid], isvalue=is_shape)
scale_shape_discrete = scale_shape
scale_shape_binned = aesthetic_scale_template("shape", "binned"; known=[:values, :solid], isvalue=is_shape)

@testitem "shape scale" setup=[TidierPlotsSetup] begin
    s = scale_shape(values=["circle", "triangle"])
    @test s.palette[:marker](["a", "b", "a"]) == [:circle, :utriangle, :circle]
    @test_throws ArgumentError s.palette[:marker](["a", "b", "c"])
    # a mapped shape does not need an explicit scale
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, shape = species)) + geom_point()
    @test plot_will_render(p)
    @test plot_will_render(p + geom_point(shape="square open"))
end
