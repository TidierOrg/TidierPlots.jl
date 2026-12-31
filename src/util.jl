"""
    TidierPlots_set(option, value)

Change a setting for all plots, with `value` as `true` or `false`.

# Options

- `"plot_show"` (default `true`): display plots when they are created. Use `false` in notebooks, which display the last value themselves
- `"plot_log"` (default `true`): print a summary of a plot when it is created
- `"plot_pluto"`: whether plots are shown for Pluto.jl. Set when the package is loaded
- `"verbose"` (default `false`): print what is given to Makie, to find mistakes

# Examples

```julia
TidierPlots_set("plot_show", false)
TidierPlots_set("plot_log", false)
```
"""
function TidierPlots_set(option::AbstractString, value::Bool)
    if option == "plot_pluto"
        plot_pluto[] = value
    elseif option == "plot_log"
        plot_log[] = value
    elseif option == "plot_show"
        plot_show[] = value
    elseif option == "verbose"
        verbose[] = value
    else
        throw(ArgumentError("That is not a valid option."))
    end
end

"""
    c(values...)

Combine values and vectors into one vector, as in R.

# Examples

```julia
c("red", "blue")
c(1, 2:4)
```
"""
function c(args...)
    return reduce(vcat, args)
end

function do_nothing(aes_dict, args_dict, required_aes, plot_data)
    return (aes_dict, args_dict, required_aes, plot_data)
end

function accepted_options_by_type(type::Symbol)
    # geometries are drawn as a combination of these
    type == :Geometry && return union(accepted_options_by_type.((:Poly, :Lines, :Scatter))...)
    type == :Ribbon && return union(accepted_options_by_type(:Band), (:strokecolor, :strokewidth, :linewidth, :linestyle, :outline_type))
    type == :ArrowPath && return (:color, :linewidth, :linestyle, :linecap, :joinstyle, :miter_limit, :alpha)
    type == :DotStacks && return (:color, :strokecolor, :strokewidth, :alpha, :low, :high, :places, :dotsize, :binaxis, :stackdir)
    type == :Raster && return (:color, :alpha, :interpolate, :hjust, :vjust)
    lowercase_type = Symbol(lowercase(string(type)))
    return Makie.attribute_names(Plot{getfield(Makie, lowercase_type)})
end
