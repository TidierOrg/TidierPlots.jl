struct AxisOptions
    opt::Dict{Symbol,Any}
    palette::Dict
    legend_options::Dict
end

struct Geom
    aes::Dict
    args::Dict
    required_aes::AbstractArray
    special_aes::Dict
    data::Union{Nothing,DataFrame}
    visual::Symbol
    axis_options::AxisOptions
    pre_function::Function
    post_function::Function
    grouping_aes::Vector{Symbol}
end

Base.@kwdef struct FacetOptions
    wrap::Bool = false # the variables of facet_wrap are in `cols`
    rows::Vector = []
    cols::Vector = []
    nrow::Union{Integer,Nothing} = nothing
    ncol::Union{Integer,Nothing} = nothing
    free_x::Bool = false
    free_y::Bool = false
    labels::Symbol = :all # where the strips are
    labeller::Any = nothing
    space_x::Bool = false
    space_y::Bool = false
    axes::String = "margins"
    axis_labels::String = "all"
    strip_position::String = "top"
    dir::String = "lt"
    as_table::Bool = true
    margins::Union{Bool,Vector{String}} = false
    drop::Bool = true
end

struct GGPlot
    geoms::AbstractArray
    default_aes::Dict
    data::Union{Nothing,DataFrame}
    axis_options::AxisOptions
    theme::Makie.Attributes
    facet_options::Union{FacetOptions,Nothing}
end

struct Aesthetics
    positional::AbstractArray
    named::Dict
end

struct GGPlotGrid
    plots::Vector{GGPlot}
    grid::Any
end

struct GGPlotGridSpec
    ncol::Int
    nrow::Int
    byrow::Bool
    widths::Vector{Int}
    heights::Vector{Int}
end


# a complete theme: a theme for Makie, and changes to it
struct GGTheme
    base::Makie.Attributes
    options::AxisOptions
end
