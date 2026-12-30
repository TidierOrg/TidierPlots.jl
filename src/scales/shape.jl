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

"""
Internal function. Converts args_dict to AxisOptions.
"""
function shape_scale_to_ggoptions(args_dict::Dict)
    palette = Dict{Symbol,Function}()

    shape_list = length(args_dict[:values]) > 0 ? to_marker.(args_dict[:values]) : _default_shapes

    function shape_lookup_discrete(input)
        if length(unique(input)) > length(unique(shape_list))
            throw(ArgumentError("Too many unique values for shape scale. Choose a different scale or increase the number of shapes. ($(length(unique(input))) values, $(length(unique(shape_list))) shapes available)"))
        end

        input_as_int = levelcode.(CategoricalArray(input))

        return shape_list[input_as_int]
    end

    palette[:marker] = shape_lookup_discrete

    return AxisOptions(
        Dict(),
        palette,
        Dict(:marker => merge(Dict(:guide => :legend), args_dict))
    )
end

scale_shape = color_scale_template(
    "shape",
    shape_scale_to_ggoptions,
    "discrete"; known=[_guide_scale_options; :values], isvalue=is_shape
)

scale_shape_discrete = color_scale_template(
    "shape",
    shape_scale_to_ggoptions,
    "discrete"; known=[_guide_scale_options; :values], isvalue=is_shape
)

@testitem "shape scale" setup=[TidierPlotsSetup] begin
    s = scale_shape(values=["circle", "triangle"])
    @test s.palette[:marker](["a", "b", "a"]) == [:circle, :utriangle, :circle]
    @test_throws ArgumentError s.palette[:marker](["a", "b", "c"])
    # a mapped shape does not need an explicit scale
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, shape = species)) + geom_point()
    @test plot_will_render(p)
    @test plot_will_render(p + geom_point(shape="square open"))
end
