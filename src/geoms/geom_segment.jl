function handle_segment(aes_dict::Dict{Symbol,Pair},
    args_dict::Dict{T,Any}, required_aes::Vector{String}, plot_data::DataFrame) where {T}

    # Makie.linesegments expects points as consecutive pairs: [p1, p2, p3, p4, ...]
    # where segments are p1-p2, p3-p4, etc.
    interleave(from, to) = vec(permutedims(hcat(evaluate_aes(aes_dict[from], plot_data), evaluate_aes(aes_dict[to], plot_data))))

    # every row is there twice, so that other aesthetics can still use all columns
    new_data = repeat(plot_data, inner=2)
    new_data.__x = interleave(:x, :xend)
    new_data.__y = interleave(:y, :yend)

    new_aes_dict = Dict{Symbol,Pair}(k => v for (k, v) in aes_dict if !(k in (:x, :y, :xend, :yend)))
    new_aes_dict[:x] = :__x => identity
    new_aes_dict[:y] = :__y => identity

    return (new_aes_dict, args_dict, ["x", "y"], new_data)
end

"""
    geom_segment(aes(...), ...)
    geom_segment(plot::GGPlot, aes(...), ...)

Draws line segments between pairs of points.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.LineSegments)

# Required Aesthetics

- `x`: x-coordinate of segment start
- `y`: y-coordinate of segment start
- `xend`: x-coordinate of segment end
- `yend`: y-coordinate of segment end

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `color` / `colour`
- `colormap` / `palette`
- `linestyle` / `linetype`
- `linewidth`
- `lineend`: "butt" (default), "round" or "square"
- `arrow`: arrow heads, see [`arrow`](@ref)
- `alpha`

# Examples

```julia
df = DataFrame(
    x = [1, 2, 3],
    y = [1, 2, 1],
    xend = [2, 3, 4],
    yend = [2, 1, 2]
)

ggplot(df, @aes(x = x, y = y, xend = xend, yend = yend)) +
    geom_segment()
```
"""
geom_segment = geom_template("geom_segment", ["x", "y", "xend", "yend"], :LineSegments;
    pre_function = handle_segment,
    grouping_aes = [:color, :colour])

 @testitem "geom_segment" setup=[TidierPlotsSetup] begin
    df_segment = DataFrame(
      x = [1, 2, 3],
      y = [1, 2, 1],
      xend = [2, 3, 4],
      yend = [2, 1, 2]
    )

    t = ggplot(df_segment, @aes(x = x, y = y, xend = xend, yend = yend)) +
        geom_segment() + labs(x = "", y = "")

    # Makie's LineSegments expects interleaved points: [start1, end1, start2, end2, ...]
    x_interleaved = Float64[1, 2, 2, 3, 3, 4]
    y_interleaved = Float64[1, 2, 2, 1, 1, 2]

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :LineSegments,
              x_interleaved,
              y_interleaved; color = :black)
          ]
        )
      )
    )

    @test plot_images_equal(t, m)

    # Test alternative syntax with geom receiving plot
    t2 = geom_segment(ggplot(df_segment), @aes(x = x, y = y, xend = xend, yend = yend)) + labs(x = "", y = "")

    @test plot_images_equal(t, t2)
  end