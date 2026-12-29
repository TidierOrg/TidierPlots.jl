"""
    geom_text(aes(...), ...)
    geom_text(plot::GGPlot, aes(...), ...)

Plot text on a graph.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Text)

# Required Aesthetics

- `x`
- `y`
- `text` / `label`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `color` / `colour`
- `colormap` / `palette`
- `align`: tuple of positions (e.g. `(:left, :bottom)`)
- `font`
- `justification`
- `rotation`
- `fontsize` / `size`
- `strokewidth`
- `strokecolor`
- `glowwidth` / `glow`
- `glowcolor` / `glowcolour`
- `word_wrap_width`
- `alpha`

# Examples

```julia
df = DataFrame(
    x = [1,1,2,2],
    y = [1,2,1,2],
    t = ["A", "B", "C", "D"]
)

ggplot(df, @aes(x=x, y=y, text=t, color=t)) + geom_text()

ggplot(df, @aes(x=x, y=y, color=t)) +
    geom_text(@aes(text=t), fontsize=24, align=(:left, :bottom), font=:bold) +
    geom_point() +
    lims(x = (0, 3), y = (0, 3))
```
"""
geom_text = geom_template("geom_text", ["x", "y"], :Text;
    special_aes=Dict(:label => :text, :size => :fontsize))


# every label has its own box
function handle_label(aes_dict, args_dict, required_aes, plot_data)
    plot_data = copy(plot_data)
    plot_data.__label = 1:nrow(plot_data)
    aes_dict[:group] = :__label => identity
    # makie has separate settings for the text, the box, and the outline of the box
    if haskey(args_dict, "alpha")
        get!(args_dict, "text_alpha", args_dict["alpha"])
        get!(args_dict, "stroke_alpha", args_dict["alpha"])
    end
    return (aes_dict, args_dict, required_aes, plot_data)
end

"""
    geom_label(aes(...), ...)
    geom_label(plot::GGPlot, aes(...), ...)

Plot text on a graph.

The text is drawn on a box, which can be changed with `fill`, `padding`, `cornerradius`,
`strokecolor` and `strokewidth`.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.TextLabel)

# Required Aesthetics

- `x`
- `y`
- `text` / `label`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `color` / `colour`
- `colormap` / `palette`
- `align`: tuple of positions (e.g. `(:left, :bottom)`)
- `font`
- `justification`
- `rotation`
- `fontsize` / `size`
- `strokewidth`
- `strokecolor`
- `glowwidth` / `glow`
- `glowcolor` / `glowcolour`
- `word_wrap_width`
- `alpha`

# Examples

```julia
df = DataFrame(
    x = [1,1,2,2],
    y = [1,2,1,2],
    t = ["A", "B", "C", "D"]
)

ggplot(df, @aes(x=x, y=y, text=t, color=t)) + geom_label()

ggplot(df, @aes(x=x, y=y, color=t)) +
    geom_label(@aes(text=t), fontsize=24, align=(:left, :bottom), font=:bold) +
    geom_point() +
    lims(x = (0, 3), y = (0, 3))
```
"""
geom_label = geom_template("geom_label", ["x", "y"], :TextLabel;
    pre_function=handle_label,
    special_aes=Dict(
        :label => :text, :size => :fontsize,
        :color => :text_color, :colour => :text_color,
        :fill => :background_color,
        :align => :text_align, :rotation => :text_rotation,
        :glow => :text_glowwidth, :glowwidth => :text_glowwidth,
        :glowcolor => :text_glowcolor, :glowcolour => :text_glowcolor
    ))

@testitem "geom_text" setup = [TidierPlotsSetup] begin
    t = ggplot(penguins) +
        geom_text(aes(x=:bill_length_mm, y=:bill_depth_mm, text=:species))

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :Text,
              penguins.bill_length_mm,
              penguins.bill_depth_mm;
              text=String.(penguins.species))
          ]
        )
      )
    )

    @test plot_images_equal(t, m)

  end

@testitem "geom_label" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=[1, 1, 2, 2], y=[1, 2, 1, 2], t=["A", "B", "C", "D"])
    p = ggplot(df, aes(x=:x, y=:y, label=:t))
    @test plot_images_equal(p + geom_text(), ggplot(df, aes(x=:x, y=:y, text=:t)) + geom_text())
    @test plot_will_render(p + geom_label(aes(color=:t), size=24))
    @test plot_will_render(p + geom_label(aes(fill=:t), color="white", strokewidth=0, alpha=0.8, align=(:left, :center)))
    @test plot_will_render(p + geom_label(aes(fill=:y)) + coord_flip())
end
