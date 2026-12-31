# an error bar as three line segments: the range, and the two ends
function _errorbar_segments(at, lo, hi, width)
    p, q = Float64[], Float64[]
    for (a, l, h) in zip(at, lo, hi)
        append!(p, (a, a, a - width / 2, a + width / 2, a - width / 2, a + width / 2))
        append!(q, (l, h, l, l, h, h))
    end
    return p, q
end

function _stat_errorbar(args_dict, plot_data, at, lo, hi)
    ticks = get!(args_dict, :axis_options, Dict{Symbol,Any}())
    width = pop!(args_dict, :width)
    plot_data, width = dodged(plot_data, at, args_dict, ticks, width)
    p, q = _errorbar_segments(plot_data[!, at], plot_data[!, lo], plot_data[!, hi], width)
    out = repeat(select(plot_data, Not(intersect([:x, :y, at, lo, hi], propertynames(plot_data)))), inner=6)
    return p, q, out
end

function compute_errorbar(aes_dict, args_dict, required_aes, plot_data)
    p, q, out = _stat_errorbar(args_dict, plot_data, :x, :ymin, :ymax)
    out.x, out.y = p, q
    return (aes_dict, args_dict, ["x", "y"], out)
end

function compute_errorbarh(aes_dict, args_dict, required_aes, plot_data)
    p, q, out = _stat_errorbar(args_dict, plot_data, :y, :xmin, :xmax)
    out.x, out.y = q, p
    return (aes_dict, args_dict, ["x", "y"], out)
end

"""
    geom_errorbar(aes(...), ...)
    geom_errorbar(plot::GGPlot, aes(...), ...)

Represents data as a vertical interval.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Rangebars)

# Required Aesthetics

- `x`, `ymin` and `ymax`, or `y`, `xmin` and `xmax` for a horizontal range

# Optional Aesthetics (see [`aes`](@ref))

- NA

# Optional Arguments

- `color` / `colour`
- `direction=:y`
- `linewidth`
- `width`: length of the ends, in data units
- `whiskerwidth`: length of the ends in pixels

# Examples

```julia
df = DataFrame(
    trt   = [1, 1, 2, 2],
    resp  = [1, 5, 3, 4],
    group = [1, 2, 1, 2],
    lower = [0.8, 4.6, 2.4, 3.6],
    upper = [1.1, 5.3, 3.3, 4.2],
)

ggplot(df, @aes(x = trt, ymin = lower, ymax = upper)) +
    geom_errorbar(width=0.2, linewidth=2)
```
"""
function geom_errorbar(args...; kwargs...)
    aes_dict, args_dict = extract_plot_aes(args, kwargs)

    args_dict["geom_name"] = "geom_errorbar"
    if haskey(args_dict, "width")
        # the width is in data units, which Rangebars does not support
        return build_geom(aes_dict, args_dict, ["x", "ymin", "ymax"], :LineSegments;
            post_function=compute_errorbar, grouping_aes=[:color, :colour])
    end

    return build_geom(aes_dict, args_dict,
        ["x", "ymin", "ymax"], # required aesthetics
        :Rangebars; # function for visual layer
        special_aes = Dict(:fill => :color))
end

function geom_errorbar(plot::GGPlot, args...; kwargs...)
    return plot + geom_errorbar(args...; kwargs...)
end


"""
    geom_errorbarh(aes(...), ...)
    geom_errorbarh(plot::GGPlot, aes(...), ...)

Represents data as a horizontal interval.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Rangebars)

# Required Aesthetics

- `y`
- `xmin`
- `xmax`

# Optional Aesthetics (see [`aes`](@ref))

- NA

# Optional Arguments

- `color` / `colour`
- `direction=:x`
- `linewidth`
- `width`: length of the ends, in data units
- `whiskerwidth`: length of the ends in pixels

# Examples

```julia
df = DataFrame(
    trt   = [1, 1, 2, 2],
    resp  = [1, 5, 3, 4],
    group = [1, 2, 1, 2],
    lower = [0.8, 4.6, 2.4, 3.6],
    upper = [1.1, 5.3, 3.3, 4.2],
)

ggplot(df, @aes(y = trt, xmin = lower, xmax = upper)) +
    geom_errorbarh(linewidth=2)
```
"""
function geom_errorbarh(args...; kwargs...)
    aes_dict, args_dict = extract_plot_aes(args, kwargs)

    args_dict["geom_name"] = "geom_errorbarh"
    if haskey(args_dict, "width")
        # the width is in data units, which Rangebars does not support
        return build_geom(aes_dict, args_dict, ["y", "xmin", "xmax"], :LineSegments;
            post_function=compute_errorbarh, grouping_aes=[:color, :colour])
    end
    args_dict["errorbar_direction"] = :x

    return build_geom(aes_dict, args_dict,
        ["y", "xmin", "xmax"], # required aesthetics
        :Rangebars; # function for visual layer
        special_aes = Dict(:fill => :color))

end

function geom_errorbarh(plot::GGPlot, args...; kwargs...)
    return plot + geom_errorbarh(args...; kwargs...)
end

@testitem "geom_errorbar" setup=[TidierPlotsSetup] begin
    categories = [1, 2, 3, 4]
    n = length(categories)

    mean_values = rand(n)  # Random mean values for demonstration
    errors = rand(n) / 2   # Random error values for demonstration

    LowerBound = mean_values .- errors
    UpperBound = mean_values .+ errors

    df_errorbar = DataFrame(
      cat_numeric=categories,
      MeanValue=mean_values,
      LowerBound=LowerBound,
      UpperBound=UpperBound)

    t = ggplot(df_errorbar, @aes(x = cat_numeric, y = MeanValue, ymin = LowerBound, ymax = UpperBound)) +
        geom_point() + # to show the mean value
        geom_errorbar() # width of the horizontal line at the top and bottom of the error bar

    t2 = @chain ggplot(df_errorbar, @aes(x = cat_numeric, y = MeanValue, ymin = LowerBound, ymax = UpperBound)) begin
      geom_point()
      geom_errorbar()
    end

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :Scatter,
              df_errorbar.cat_numeric,
              df_errorbar.MeanValue),
            Makie.PlotSpec(
              :Rangebars,
              df_errorbar.cat_numeric,
              df_errorbar.LowerBound,
              df_errorbar.UpperBound)
          ]; xlabel="cat_numeric", ylabel="MeanValue"
        )
      )
    )

    @test plot_images_equal(t, m)
    @test plot_images_equal(t2, m)

    t3 = @chain ggplot(df_errorbar, @aes(y = cat_numeric, x = MeanValue, xmin = LowerBound, xmax = UpperBound)) begin
      geom_point()
      geom_errorbarh()
    end

    t4 = ggplot(df_errorbar, @aes(y = cat_numeric, x = MeanValue, xmin = LowerBound, xmax = UpperBound)) +
         geom_point() + # to show the mean value
         geom_errorbarh()

    m2 = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :Scatter,
              df_errorbar.MeanValue,
              df_errorbar.cat_numeric),
            Makie.PlotSpec(
              :Rangebars,
              df_errorbar.cat_numeric,
              df_errorbar.LowerBound,
              df_errorbar.UpperBound; direction=:x)
          ]; xlabel="cat_numeric", ylabel="MeanValue"
        )
      )
    )

    @test plot_images_equal(t3, m2)
    @test plot_images_equal(t4, m2)

  end

@testitem "geom_errorbar options after a plot" setup=[TidierPlotsSetup] begin
    df = DataFrame(t=[1, 2], lo=[1.0, 2], hi=[2.0, 4])
    p = ggplot(df)
    @test geom_errorbar(p, aes(x=:t, ymin=:lo, ymax=:hi); linewidth=5).geoms[1].args["linewidth"] == 5
    @test geom_errorbarh(p, aes(y=:t, xmin=:lo, xmax=:hi); linewidth=5).geoms[1].args["linewidth"] == 5
    # ends in data units
    ends = only(TidierPlots.as_GridLayout(geom_errorbarh(p, aes(y=:t, xmin=:lo, xmax=:hi); width=0.5)).content[1][2].plots)
    @test ends.type == :LineSegments
    @test ends.args[1][1:6] == [1, 2, 1, 1, 2, 2]
    @test ends.args[2][1:6] == [1, 1, 0.75, 1.25, 0.75, 1.25]
end
