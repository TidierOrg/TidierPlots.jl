function compute_arrows(aes_dict, args_dict, required_aes, plot_data)
    out = copy(plot_data)
    out.u, out.v = out.xend .- out.x, out.yend .- out.y
    return (aes_dict, args_dict, ["x", "y", "u", "v"], out)
end

"""
    geom_arrows(aes(...), ...)
    geom_arrows(plot::GGPlot, aes(...), ...)

Draw arrows from one point to another.

# Required Aesthetics

- `x`, `y`: the start of the arrow
- `xend`, `yend`: the tip of the arrow

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`

# Optional Arguments

- `color` / `colour`, `alpha`
- `linewidth`: width of the shaft
- `tipwidth`, `tiplength`, and other options of Makie.arrows2d

# Examples

```julia
df = DataFrame(x = [1, 2], y = [1, 1], xend = [2, 3], yend = [2, 1.5])
ggplot(df, @aes(x = x, y = y, xend = xend, yend = yend)) + geom_arrows()
```
"""
geom_arrows = geom_template("geom_arrows", ["x", "y", "xend", "yend"], :Arrows2D;
    post_function=compute_arrows, special_aes=Dict(:linewidth => :shaftwidth))

"""
    geom_bracket(aes(...), ...)
    geom_bracket(plot::GGPlot, aes(...), ...)

Draw brackets between two points, with an optional label. Categories on an axis are at 1, 2, 3...

# Required Aesthetics

- `x`, `y`: one end of the bracket
- `xend`, `yend`: the other end

# Optional Aesthetics (see [`aes`](@ref))

- `label`
- `color` / `colour`

# Optional Arguments

- `label`, `color` / `colour`, `linewidth`, `linestyle` / `linetype`
- `size`: size of the label
- `style`: `:curly` (default) or `:square`
- `orientation`: `:up` (default) or `:down`
- `width`, `offset`, and other options of Makie.bracket

# Examples

```julia
penguins = penguins_data();
df = DataFrame(x = [1], xend = [2], y = [61], text = ["n.s."])
ggplot(penguins, @aes(x = species, y = bill_length_mm)) + geom_boxplot() +
    geom_bracket(@aes(x = x, xend = xend, y = y, yend = y, label = text), data = df, style = :square) +
    coord_cartesian(ylim = (30, 65))
```
"""
geom_bracket = geom_template("geom_bracket", ["x", "y", "xend", "yend"], :Bracket;
    special_aes=Dict(:label => :text, :size => :fontsize))

@testitem "geom_arrows and geom_bracket" setup = [TidierPlotsSetup] begin
    df = DataFrame(x=[1, 2], y=[1, 1], xend=[2, 4], yend=[2, 1.5], g=["u", "v"])
    p = ggplot(df, @aes(x = x, y = y, xend = xend, yend = yend))
    axis(p) = TidierPlots.as_GridLayout(p).content[1][2]
    arrows = only(axis(p + geom_arrows(linewidth=5)).plots)
    @test arrows.args == [[1, 2], [1, 1], [1, 2], [1, 0.5]]
    @test arrows.kwargs[:shaftwidth] == 5
    @test only(axis(p + geom_arrows() + coord_flip()).plots).args == [[1, 1], [1, 2], [1, 0.5], [1, 2]]
    @test plot_will_render(p + geom_arrows(@aes(color = g)))
    @test plot_will_render(p + geom_arrows() + coord_flip())
    days = DataFrame(x=[Date(2024)], xend=[Date(2024, 2)], y=[1], yend=[2])
    @test only(only(axis(ggplot(days, @aes(x = x, y = y, xend = xend, yend = yend)) + geom_arrows()).plots).args[3]) == 31

    brackets = only(axis(p + geom_bracket(@aes(label = g), size=20)).plots)
    @test brackets.kwargs[:text] == ["u", "v"]
    @test only(axis(p + geom_bracket() + coord_flip()).plots).args == [[1, 1], [1, 2], [2, 1.5], [2, 4]]
    @test plot_will_render(p + geom_bracket(@aes(label = g, color = g), style=:square))
    @test plot_will_render(p + geom_bracket(label="both", color="red"))
end
