"""
    geom_template(name, required_aes, visual; pre_function, post_function, special_aes = Dict(), extra_args = Dict(), grouping_aes = Symbol[], key_glyph = nothing)

Make a new geom, which is a function that adds layers, from any plot of Makie.

# Arguments

- `name`: its name, such as "geom_mine"
- `required_aes`: the names of aesthetics that are the positional arguments of the plot of Makie, in this order, such as `["x", "y"]`
- `visual`: the plot of Makie, such as `:Scatter`. All of its attributes are arguments and aesthetics of the new geom, and so are the names that ggplot2 uses for them, such as `size`
- `key_glyph`: what a legend shows, such as "point", "path" or "rect". See [`draw_key_point`](@ref). Without it, the geom has no legend
- `special_aes`: other names for attributes of Makie, such as `Dict(:fill => :color)`
- `extra_args`: default arguments, such as `Dict("markersize" => 20)`
- `grouping_aes`: aesthetics that divide the data into groups, which are drawn as plots of their own
- `pre_function`: a function of the aesthetics (a `Dict`), the arguments (a `Dict` with names that are strings), the required aesthetics and the data, which is called before anything else is done. It
  returns the same four things
- `post_function`: a similar function that is called when the aesthetics have been evaluated, separately in each facet. The names of arguments are symbols, and the data has a column for each aesthetic. To
  calculate something, [`stat_template`](@ref) is easier

# Examples

```julia
geom_stairs = geom_template("geom_stairs", ["x", "y"], :Stairs; key_glyph = "path");
ggplot(economics_data(), @aes(date, unemploy)) + geom_stairs(color = "blue")
```
"""
function geom_template(name::AbstractString,
                       required_aes::AbstractArray,
                       spec_api_function::Symbol;
                       pre_function::Function = do_nothing,
                       post_function::Function = do_nothing,
                       special_aes::Dict = Dict(),
                       extra_args::Dict = Dict(),
                       grouping_aes::Vector{Symbol} = Symbol[],
                       key_glyph = nothing)

    isnothing(key_glyph) || (extra_args = merge(Dict{Any,Any}(extra_args), Dict("key_glyph" => key_glyph)))
    # bars need x or y, and the first position without a name is x
    extract_geom_aes = make_aes_extractor(name in ("geom_bar", "geom_smooth") && isempty(required_aes) ? ["x", "y"] : required_aes)

    function geom_function(args...; kwargs...)
        aes_dict, args_dict = extract_geom_aes(args, kwargs)
        args_dict["geom_name"] = name
        args_dict = merge(extra_args, args_dict)

        return build_geom(aes_dict, args_dict,
            required_aes,
            spec_api_function;
            special_aes = special_aes,
            pre_function = pre_function,
            post_function = post_function,
            grouping_aes = grouping_aes)
    end

    function geom_function(plot::GGPlot, args...; kwargs...)
        return plot + geom_function(args...; kwargs...)
    end

    return geom_function
end
