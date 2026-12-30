"""
    geom_violin(aes(...), ...)
    geom_violin(plot::GGPlot, aes(...), ...)

Represents data as a violin plot.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Violin)

# Required Aesthetics

- `x` (integer or categorical)
- `y` (numeric)

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour` (used in conjunction with `dodge`)
- `dodge`

# Optional Arguments

- `orientation=:vertical`: orientation of box (`:vertical` or `:horizontal`)
- `width=1`
- `gap=0.2`
- `show_notch=false`
- `nothchwidth=0.5`
- `show_median=true`
- `dodge_gap=0.03`
- `trim=false`: end the violins at the largest and smallest values

# Examples

```julia
penguins = penguins_data();

ggplot(penguins, @aes(x=species, y=bill_length_mm)) +
    geom_violin()

ggplot(penguins, @aes(x=species, y=bill_length_mm)) +
    geom_violin(orientation=:horizontal)

ggplot(penguins, @aes(x=species, y=bill_length_mm, fill=sex, dodge=sex)) +
    geom_violin()
```
"""
function violin_groups(aes_dict::Dict{Symbol,Pair},
    args_dict::Dict, required_aes::Vector{String}, plot_data::DataFrame)
    if get(args_dict, "position", "dodge") == "dodge" && !haskey(aes_dict, :dodge) && haskey(aes_dict, :x)
        for a in (:fill, :color, :colour)
            haskey(aes_dict, a) || continue
            col = aes_dict[a][1]
            if _is_discrete(plot_data[!, col]) && !same_variable(plot_data, aes_dict[a], aes_dict[:x])
                aes_dict[:dodge] = col => identity
                break
            end
        end
    end
    if haskey(args_dict, "width") && !haskey(args_dict, "gap")
        args_dict["gap"] = 0
    end
    if haskey(args_dict, "trim") # ggplot2's name for ending the violin at the data
        pop!(args_dict, "trim") && (args_dict["datalimits"] = extrema)
    end
    return (aes_dict, args_dict, required_aes, plot_data)
end

geom_violin = geom_template("geom_violin", ["x", "y"], :Violin;
    pre_function=violin_groups,
    special_aes=Dict(
        :fill => :color,
        :color => :strokecolor,
        :colour => :strokecolor
    ),
    grouping_aes=[:strokecolor, :color, :dodge]
)

@testitem "geom_violin" setup = [TidierPlotsSetup] begin
    t = ggplot(penguins) +
        geom_violin(@aes(x = species, y = bill_length_mm))

    cat_array = CategoricalArrays.CategoricalArray(penguins.species)

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :Violin,
              levelcode.(cat_array),
              penguins.bill_length_mm)
          ]; xticks=(unique(levelcode.(cat_array)),
            unique(cat_array))
        )
      )
    )

    @test plot_images_equal(t, m)
  end

@testitem "violins are drawn side by side" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = species, y = bill_length_mm, fill = sex))
    @test plot_images_equal(p + geom_violin(), p + geom_violin(@aes(dodge = sex)))
    @test !plot_images_equal(p + geom_violin(), p + geom_violin(position="identity"))
    @test plot_will_render(p + geom_violin(trim=true, width=0.8))
end
