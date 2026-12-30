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

- `color` / `colour`, `size`, `alpha`, `angle`, `hjust`, `vjust`, `family`, `fontface`

# Optional Arguments

- `hjust`, `vjust`: the place of the text relative to the point, from 0 (the text starts at the point) to 1 (it ends there).
  They can also be "left", "center", "right", "top" or "bottom", or "inward" or "outward" to align the text to the middle or
  the edges of the plot. The default is 0.5
- `align`: both of these as a tuple (e.g. `(:left, :bottom)`)
- `nudge_x`, `nudge_y`: move the text by a distance, in data units
- `angle`: in degrees
- `size` / `fontsize`: the height of the text. The default is 14
- `size_unit`: the unit of `size`: "px" (default), "pt", "mm", "cm", "in" or "pc"
- `family`: "sans", "serif", "mono" or the name of a font
- `fontface`: "plain", "bold", "italic" or "bold.italic"
- `lineheight`: the distance between lines of text
- `parse`: whether labels are math in LaTeX notation, such as `"x^2"`
- `check_overlap`: leave out labels that would cover an earlier one. The size of the text is estimated, for a plot of 500 by
  400 pixels
- `color` / `colour`, `alpha`
- `strokewidth`, `strokecolor`, `glowwidth` / `glow`, `glowcolor` / `glowcolour`, `word_wrap_width`
- `stat`: with "count", the rows at each `x` or `y` are counted as in `geom_bar`. Use the results with [`after_stat`](@ref)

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
    post_function=stat_text,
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

- `color` / `colour`, `size`, `alpha`, `angle`, `hjust`, `vjust`, `family`, `fontface`, `fill`

# Optional Arguments

- `hjust`, `vjust`: the place of the text relative to the point, from 0 (the text starts at the point) to 1 (it ends there).
  They can also be "left", "center", "right", "top" or "bottom", or "inward" or "outward" to align the text to the middle or
  the edges of the plot. The default is 0.5
- `align`: both of these as a tuple (e.g. `(:left, :bottom)`)
- `nudge_x`, `nudge_y`: move the text by a distance, in data units
- `angle`: in degrees
- `size` / `fontsize`: the height of the text. The default is 14
- `size_unit`: the unit of `size`: "px" (default), "pt", "mm", "cm", "in" or "pc"
- `family`: "sans", "serif", "mono" or the name of a font
- `fontface`: "plain", "bold", "italic" or "bold.italic"
- `lineheight`: the distance between lines of text
- `parse`: whether labels are math in LaTeX notation, such as `"x^2"`
- `check_overlap`: leave out labels that would cover an earlier one. The size of the text is estimated, for a plot of 500 by
  400 pixels
- `color` / `colour`, `alpha`, `fill`
- `strokewidth`, `strokecolor`, `glowwidth` / `glow`, `glowcolor` / `glowcolour`, `word_wrap_width`
- `stat`: with "count", the rows at each `x` or `y` are counted as in `geom_bar`. Use the results with [`after_stat`](@ref)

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
    post_function=stat_text,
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
              text=String.(penguins.species), align=(:center, :center))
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

# issue 110
@testitem "labels of counts" setup=[TidierPlotsSetup] begin
    first_axis(x) = x isa Makie.BlockSpec ? x : first_axis(x.content[1][2])
    text(p) = only(q for q in first_axis(TidierPlots.as_GridLayout(p)).plots if q.type == :Text)
    df = DataFrame(x=["a", "a", "a", "b"], g=["u", "u", "v", "v"], n=[1, 2, 3, 4])
    p = ggplot(df, aes(x=:x)) + geom_bar()
    q = text(p + geom_text(aes(label=after_stat(:count)), stat="count"))
    @test q.args[1] == [1, 2]
    @test q.args[2] == [3, 1]
    @test q.kwargs[:text] == ["3", "1"]
    @test text(p + geom_text(@aes(label = after_stat(prop)), stat="count")).kwargs[:text] == ["0.75", "0.25"]
    # the place of the label can be changed
    @test text(p + geom_text(@aes(y = after_stat(count / 2), label = after_stat(count)), stat="count")).args[2] == [1.5, 0.5]
    @test text(p + geom_text(aes(weight=:n, label=after_stat(:count)), stat="count")).kwargs[:text] == ["6", "4"]
    # horizontal bars
    q = text(ggplot(df, aes(y=:x)) + geom_bar() + geom_text(aes(label=after_stat(:count)), stat="count"))
    @test q.args[1] == [3, 1]
    @test q.args[2] == [1, 2]

    dodge = ggplot(penguins, @aes(x = species, fill = sex)) + geom_bar(position="dodge") +
            geom_text(@aes(label = after_stat(count), group = sex), stat="count", position="dodge", align=(:center, :bottom))
    @test plot_will_render(dodge)
    @test plot_will_render(p + geom_label(aes(label=after_stat(:count)), stat="count") + facet_wrap(:g))
    # a bar for each count is the same as geom_bar
    @test plot_images_equal(p, ggplot(df, aes(x=:x)) + geom_col(stat="count"))

    @test_throws ArgumentError draw_ggplot(p + geom_text(aes(y=:n, label=after_stat(:count)), stat="count"))
    @test_throws "geom_col" draw_ggplot(ggplot(df, aes(x=:x)) + geom_bar(stat="identity"))
    @test_throws ArgumentError draw_ggplot(ggplot(df, aes(x=:n)) + geom_density(stat="count"))
end
