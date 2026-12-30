"""
Internal function. Converts args_dict to AxisOptions.
"""
function size_scale_to_ggoptions(args_dict::Dict)
    palette = Dict{Symbol,Function}()
    r = get(args_dict, :range, [1, 5])

    function size_lookup_continuous(input)
        at = clamp.(rescale(input, get(args_dict, :limits, nothing)), 0, 1)
        # with `area`, the area of a point follows its value, as in ggplot2
        get(args_dict, :area, false) && (at = sqrt.(at))
        return r[1] .+ (r[2] - r[1]) .* at
    end

    palette[:markersize] = size_lookup_continuous

    return AxisOptions(
        Dict(),
        palette,
        Dict(:markersize => merge(Dict(:guide => :legend), args_dict))
    )
end

scale_size = color_scale_template(
    "size",
    size_scale_to_ggoptions,
    "continuous"; known=[_guide_scale_options; :range; :area], isvalue=Returns(false)
)
