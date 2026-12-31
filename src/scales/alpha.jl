"""
    scale_alpha(; range = (0.1, 1), name, limits, breaks, labels, ...)
    scale_alpha_binned(; range = (0.1, 1), breaks, n_breaks = 5, ...)
    scale_alpha_discrete(; range = (0.1, 1), ...)

Choose how transparent values are, from 0 (invisible) to 1. The arguments are those of [`scale_size`](@ref). See
[`scale_alpha_manual`](@ref scale_color_manual) to choose every value.
"""
scale_alpha = aesthetic_scale_template("alpha", "continuous"; known=[:range])
scale_alpha_continuous = scale_alpha
scale_alpha_binned = aesthetic_scale_template("alpha", "binned"; known=[:range])
scale_alpha_discrete = aesthetic_scale_template("alpha", "discrete"; known=[:range])
