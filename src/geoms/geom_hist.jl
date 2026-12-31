"""
    geom_histogram(aes(...), ...)
    geom_histogram(plot::GGPlot, aes(...), ...)

Represents data as a histogram.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.BarPlot)

# Required Aesthetics

- `x`, or `y` for a horizontal version

# Optional Aesthetics (see [`aes`](@ref))

- `fill`
- `color` / `colour`

# Optional Arguments

- `breaks`: the edges of the bins, or a function that calculates them from the range of the data
- `bins`: number of bins (15 by default) or a vector of bin edges
- `binwidth`: width of each bin (alternative to bins)
- `center`: value that should be at the center of a bin (useful for discrete data)
- `boundary`: value that should be at the edge of a bin
- `closed`: the edge that belongs to a bin, "left" or "right"
- `normalization`: `:none` (counts), `:density`, `:pdf` or `:probability`
- `position`: "stack" (default), "dodge", "fill" or "identity"
- `color` / `colour`
- `stroke` / `strokewidth`
- `strokecolor` / `strokecolour`

# Examples

```julia
penguins = penguins_data();

ggplot(penguins, @aes(x = bill_length_mm)) +
    geom_histogram()

ggplot(penguins, @aes(x = bill_length_mm)) +
    geom_histogram(normalization=:probability, bins=20)

# with a logarithmic scale, the bins are equally wide on the scale
ggplot(penguins, @aes(y = body_mass_g)) + geom_histogram(bins = 10) + scale_y_log10()

# For discrete/integer data, use center to align bars with tick marks
# This centers a bin on 0, so tick marks appear at bar centers
df = DataFrame(counts = [0, 0, 1, 2, 2, 2, 3])
ggplot(df, @aes(x = counts)) +
    geom_histogram(binwidth=1, center=0)
```
"""
geom_histogram = geom_template("geom_histogram", ["x"], :BarPlot;
    post_function=compute_bin,
    grouping_aes=[:color, :strokecolor],
    special_aes=Dict(
        :fill => :color,
        :color => :strokecolor,
        :colour => :strokecolor
    ))

@testitem "geom_hist" setup=[TidierPlotsSetup] begin
    t = ggplot(penguins) +
        geom_histogram(@aes(x = bill_length_mm))

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :Hist,
              penguins.bill_length_mm)
          ]; ylabel="count"
        )
      )
    )

    @test plot_images_equal(t, m)

  end

"""
    geom_freqpoly(aes(...), ...)
    geom_freqpoly(plot::GGPlot, aes(...), ...)

Show the counts of a histogram as a line. This makes it easier to compare groups.

# Required Aesthetics

- `x`, or `y` for a horizontal version

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `bins`, `binwidth`, `center`, `boundary`, `closed`, `normalization`: see [`geom_histogram`](@ref)
- `color` / `colour`, `linewidth`, `linestyle` / `linetype`, `alpha`

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(x = bill_length_mm, color = species)) + geom_freqpoly(binwidth = 2)
```
"""
geom_freqpoly = geom_template("geom_freqpoly", ["x"], :Lines;
    post_function=compute_freqpoly, grouping_aes=[:color, :colour])

@testitem "histogram groups" setup=[TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, fill = species))
    for position in ("stack", "dodge", "fill", "identity")
        @test plot_will_render(p + geom_histogram(position=position, binwidth=2))
    end
    @test plot_will_render(p + geom_histogram(bins=[30, 40, 45, 60], normalization=:density))
    @test plot_will_render(p + geom_histogram() + facet_wrap(:sex))
    @test plot_will_render(ggplot(penguins, @aes(x = bill_length_mm, color = species)) + geom_freqpoly(bins=20))
    # groups are stacked in the same plot, so the total height does not depend on the groups
    @test !plot_images_equal(p + geom_histogram(), p + geom_histogram(position="fill"))
end
