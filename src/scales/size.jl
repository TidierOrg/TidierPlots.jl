"""
    scale_size(; range = (5, 20), area = true, name, limits, breaks, labels, ...)
    scale_radius(; range = (5, 20), ...)
    scale_size_area(; max_size = 20, ...)
    scale_size_binned(; range = (5, 20), breaks, n_breaks = 5, ...)
    scale_size_discrete(; range = (5, 20), ...)

Choose the sizes of points, in pixels. The area of a point follows its value with `scale_size`, and its width with
`scale_radius`. With `scale_size_area`, a value of zero has no size. `scale_size_binned` divides the numbers into
bins that each have one size. See [`scale_size_manual`](@ref scale_color_manual) to choose every size.

# Arguments

- `range`: the smallest and the largest size
- `name`: the title of the legend
- `limits`: the numbers that have the smallest and the largest size. `nothing` stands for the end of the data
- `breaks`, `n_breaks`: the numbers that are in the legend, or about how many
- `labels`: how these numbers are written: a vector, a `Dict`, or a function such as [`label_percent`](@ref)`()`
- `transform`: a function such as `log10`, or its name
- `guide`: "legend" or "none"
"""
scale_size = aesthetic_scale_template("size", "continuous"; known=[:range, :area])
scale_size_continuous = scale_size
scale_radius = aesthetic_scale_template("size", "continuous"; known=[:range], area=false)
scale_size_binned = aesthetic_scale_template("size", "binned"; known=[:range, :area])
scale_size_discrete = aesthetic_scale_template("size", "discrete"; known=[:range, :area], area=false)

scale_size_area(args...; max_size=20, kwargs...) = scale_size(args...; range=(0, max_size), limits=(0, nothing), kwargs...)
