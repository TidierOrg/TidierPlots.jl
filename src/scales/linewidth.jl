"""
    scale_linewidth(; range = (1, 5), name, limits, breaks, labels, ...)
    scale_linewidth_binned(; range = (1, 5), breaks, n_breaks = 5, ...)
    scale_linewidth_discrete(; range = (1, 5), ...)

Choose the widths of lines, in pixels. The arguments are those of [`scale_size`](@ref). See
[`scale_linewidth_manual`](@ref scale_color_manual) to choose every width.
"""
scale_linewidth = aesthetic_scale_template("linewidth", "continuous"; known=[:range])
scale_linewidth_continuous = scale_linewidth
scale_linewidth_binned = aesthetic_scale_template("linewidth", "binned"; known=[:range])
scale_linewidth_discrete = aesthetic_scale_template("linewidth", "discrete"; known=[:range])
