jitter_positions(args::Tuple{Dict{Symbol, Pair}, Dict{Any, Any}, Vector{String}, DataFrame}) = jitter_positions(args...)

function jitter_positions(aes_dict::Dict{Symbol,Pair},
                          args_dict::Dict{Any,Any},
                          required_aes::Vector{String},
                          plot_data::DataFrame)

    # in data units, as in ggplot2
    if haskey(args_dict, "width") || haskey(args_dict, "height")
        args_dict["position"] = "jitter"
        for side in ("width", "height")
            haskey(args_dict, side) && (args_dict["position_jitter_" * side] = pop!(args_dict, side))
        end
        return (aes_dict, args_dict, required_aes, plot_data)
    end

    w = pop!(args_dict, "jitter_width",  10)   # horizontal jitter
    h = pop!(args_dict, "jitter_height", 10)   # vertical   jitter

    # uniform noise
    n = nrow(plot_data)
    
    marker_offset(x) = zip(
        round.(Int64, (rand(n) .- 0.5) .* 2w), 
        round.(Int64, (rand(n) .- 0.5) .* 2h)
    ) |> collect

    aes_dict[:marker_offset] = aes_dict[:x][1] => marker_offset

    return (aes_dict, args_dict, required_aes, plot_data)
end


"""
    geom_jitter(aes(...); ...)

Scatter plot with random position noise to mitigate over-plotting.

# Required aesthetics
- `x`
- `y`

"""
geom_jitter = geom_template(
    "geom_jitter",
    ["x", "y"],
    :Scatter;
    pre_function = jitter_positions ∘ handle_point_color_and_fill
)

@testitem "geom_jitter" setup = [TidierPlotsSetup] begin
    t = ggplot(penguins) +
      geom_jitter(@aes(x = species, y = bill_length_mm), jitter_width = 0, jitter_height = 0)

      cat_array = CategoricalArrays.CategoricalArray(penguins.species)

      m = Makie.plot(
          Makie.SpecApi.GridLayout(
              Makie.SpecApi.Axis(
                  plots = [
                      Makie.PlotSpec(:Scatter,
                        levelcode.(cat_array),
                        penguins.bill_length_mm,
                        )
                  ]; xticks=(1:3, levels(cat_array))
              )
          )
      )

      @test plot_images_equal(t, m)
  end

@testitem "geom_jitter in data units" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = species, y = bill_length_mm))
    @test plot_images_equal(p + geom_jitter(width=0, height=0), p + geom_point())
    @test plot_will_render(p + geom_jitter(@aes(color = species), width=0.2, height=0, seed=1))
end
