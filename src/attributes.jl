const _legend_geom_elements = Dict{String,DataType}(
  "geom_bar" => MarkerElement,
  "geom_col" => MarkerElement,
  "geom_histogram" => MarkerElement,
  "geom_point" => MarkerElement,
  "geom_dotplot" => MarkerElement,
  "geom_path" => LineElement,
  "geom_line" => LineElement,
  "geom_step" => LineElement,
  "geom_smooth" => LineElement,
  "geom_errorbar" => LineElement,
  "geom_errorbarh" => LineElement,
  "geom_violin" => MarkerElement,
  "geom_boxplot" => MarkerElement,
  "geom_contour" => LineElement,
  "geom_tile" => MarkerElement,
  "geom_text" => MarkerElement,
  "geom_label" => MarkerElement,
  "geom_density" => MarkerElement,
  "geom_hline" => LineElement,
  "geom_vline" => LineElement,
  "geom_contour_filled" => MarkerElement,
  "geom_density_2d" => LineElement,
  "geom_density_2d_filled" => MarkerElement,
  "geom_density2d" => LineElement,
  "geom_density2d_filled" => MarkerElement,
  "geom_segment" => LineElement,
  "geom_spoke" => LineElement,
  "geom_curve" => LineElement,
  "geom_area" => MarkerElement,
  "geom_ribbon" => MarkerElement,
  "geom_linerange" => LineElement,
  "geom_pointrange" => MarkerElement,
  "geom_polygon" => MarkerElement,
  "geom_rect" => MarkerElement,
  "geom_abline" => LineElement,
  "geom_rug" => LineElement,
  "geom_qq_line" => LineElement,
  "stat_ecdf" => LineElement,
  "geom_freqpoly" => LineElement,
  "geom_crossbar" => MarkerElement,
  "geom_count" => MarkerElement,
  "geom_jitter" => MarkerElement,
  "geom_quasirandom" => MarkerElement,
  "geom_qq" => MarkerElement,
  "geom_bin_2d" => MarkerElement,
  "geom_sf" => MarkerElement,
  "geom_map" => MarkerElement,
  "geom_hex" => MarkerElement,
  "geom_hexagons" => MarkerElement,
  "geom_raster" => MarkerElement,
  "geom_beeswarm" => MarkerElement,
  "geom_hspan" => MarkerElement,
  "geom_vspan" => MarkerElement,
  "geom_waterfall" => MarkerElement,
  "geom_voronoi" => MarkerElement,
  "geom_quantile" => LineElement,
  "geom_arrows" => LineElement,
  "geom_bracket" => LineElement,
  "geom_stem" => LineElement,
  "geom_pointline" => LineElement
);

const _legend_geom_symbols = Dict{String,Dict}(
  "geom_bar" => Dict(:marker => :rect, :markersize => 12),
  "geom_col" => Dict(:marker => :rect, :markersize => 12),
  "geom_histogram" => Dict(:marker => :rect, :markersize => 12),
  "geom_point" => Dict(:marker => :circle, :markersize => 12),
  "geom_dotplot" => Dict(:marker => :circle, :markersize => 12),
  "geom_path" => Dict(:linestyle => nothing),
  "geom_line" => Dict(:linestyle => nothing),
  "geom_step" => Dict(:linestyle => nothing),
  "geom_smooth" => Dict(:linestyle => nothing),
  "geom_errorbar" => Dict(:linestyle => nothing),
  "geom_errorbarh" => Dict(:linestyle => nothing),
  "geom_violin" => Dict(:marker => :rect, :markersize => 12),
  "geom_boxplot" => Dict(:marker => :rect, :markersize => 12),
  "geom_contour" => Dict(:linestyle => nothing),
  "geom_tile" => Dict(:marker => :rect, :markersize => 12),
  "geom_text" => Dict(:marker => 'a', :markersize => 16),
  "geom_label" => Dict(:marker => :rect, :markersize => 12),
  "geom_density" => Dict(:marker => :rect, :markersize => 12),
  "geom_hline" => Dict(:linestyle => nothing),
  "geom_vline" => Dict(:linestyle => nothing),
  "geom_rainclouds" => Dict(:marker => :rect, :markersize => 12),
  "geom_contour_filled" => Dict(:marker => :rect, :markersize => 12),
  "geom_density_2d" => Dict(:linestyle => nothing),
  "geom_density_2d_filled" => Dict(:marker => :rect, :markersize => 12),
  "geom_density2d" => Dict(:linestyle => nothing),
  "geom_density2d_filled" => Dict(:marker => :rect, :markersize => 12),
  "geom_segment" => Dict(:linestyle => nothing),
  "geom_spoke" => Dict(:linestyle => nothing),
  "geom_curve" => Dict(:linestyle => nothing),
  "geom_area" => Dict(:marker => :rect, :markersize => 12),
  "geom_ribbon" => Dict(:marker => :rect, :markersize => 12),
  "geom_linerange" => Dict(:linestyle => nothing),
  "geom_pointrange" => Dict(:marker => :circle, :markersize => 12),
  "geom_polygon" => Dict(:marker => :rect, :markersize => 12),
  "geom_rect" => Dict(:marker => :rect, :markersize => 12),
  "geom_abline" => Dict(:linestyle => nothing),
  "geom_rug" => Dict(:linestyle => nothing),
  "geom_qq_line" => Dict(:linestyle => nothing),
  "stat_ecdf" => Dict(:linestyle => nothing),
  "geom_freqpoly" => Dict(:linestyle => nothing),
  "geom_crossbar" => Dict(:marker => :rect, :markersize => 12),
  "geom_count" => Dict(:marker => :circle, :markersize => 12),
  "geom_jitter" => Dict(:marker => :circle, :markersize => 12),
  "geom_quasirandom" => Dict(:marker => :circle, :markersize => 12),
  "geom_qq" => Dict(:marker => :circle, :markersize => 12),
  "geom_bin_2d" => Dict(:marker => :rect, :markersize => 12),
  "geom_sf" => Dict(:marker => :rect, :markersize => 12),
  "geom_map" => Dict(:marker => :rect, :markersize => 12),
  "geom_hex" => Dict(:marker => :rect, :markersize => 12),
  "geom_hexagons" => Dict(:marker => :rect, :markersize => 12),
  "geom_raster" => Dict(:marker => :rect, :markersize => 12),
  "geom_beeswarm" => Dict(:marker => :circle, :markersize => 12),
  "geom_hspan" => Dict(:marker => :rect, :markersize => 12),
  "geom_vspan" => Dict(:marker => :rect, :markersize => 12),
  "geom_waterfall" => Dict(:marker => :rect, :markersize => 12),
  "geom_voronoi" => Dict(:marker => :rect, :markersize => 12),
  "geom_quantile" => Dict(:linestyle => nothing),
  "geom_arrows" => Dict(:linestyle => nothing),
  "geom_bracket" => Dict(:linestyle => nothing),
  "geom_stem" => Dict(:linestyle => nothing),
  "geom_pointline" => Dict(:linestyle => nothing)
);

const _ggplot_to_makie = Dict{Symbol,Symbol}(
  :colour => :color,
  :shape => :marker,
  :size => :markersize,
  :stroke => :strokewidth,
  :strokecolour => :strokecolor,
  :linetype => :linestyle,
  :glow => :glowwidth,
  :glowcolour => :glowcolor,
  :errorbar_direction => :direction,
  :palette => :colormap,
  :breaks => :levels,
  :lineend => :linecap,
  :linejoin => :joinstyle
);


# many options are a single number, or one for every point
const _Numbers = Union{Real,AbstractVector{<:Real}}
const _Sizes = Union{Real,Tuple{<:Real,<:Real},AbstractVector}
const _Colormap = Union{Symbol,AbstractVector,Tuple,ColorScheme,Makie.PlotUtils.ColorGradient}

# use a Union for options that accept more than one type
const _makie_expected_type = Dict{String,Type}(
  # Generic Attributes
  "depth_shift" => Float32,
  "fxaa" => Bool,
  "inspectable" => Bool,
  "model" => Any,
  "overdraw" => Bool,
  "space" => Symbol,
  "transparency" => Bool,
  "visible" => Bool,

  # Color Attributes
  "alpha" => Real,
  "color" => Any,
  "colormap" => _Colormap,
  "colorrange" => Union{Tuple{<:Real,<:Real},AbstractVector{<:Real}},
  "colorscale" => Function,
  "highclip" => Any,
  "lowclip" => Any,
  "nan_color" => Any,

  # Line Attributes
  "linestyle" => Symbol,
  "linewidth" => _Numbers,
  "step" => Symbol,

  # Stroke Attributes
  "strokecolor" => Symbol,
  "strokewidth" => _Numbers,
  "strokearound" => Bool,

  # Marker Attributes
  "marker" => Any,
  "markersize" => _Sizes,
  "markerspace" => Symbol,
  "glowwidth" => Real,
  "glowcolor" => Symbol,
  "transform_marker" => Bool,

  # Label Attributes
  "label_color" => Symbol,
  "label_font" => Symbol,
  "label_offset" => Real,
  "label_rotation" => Real,
  "label_size" => Real,

  # Text Attributes
  "align" => Any,
  "font" => Any,
  "fontsize" => _Numbers,
  "justification" => Any,
  "text" => Any,
  "word_wrap_width" => Real,

  # Transformations
  "direction" => Symbol,
  "flip" => Bool,
  "orientation" => Symbol,
  "rotation" => _Numbers,

  # BoxPlot/Violin Specific
  "weights" => Any,
  "side" => Symbol,
  "show_notch" => Bool,
  "notchwidth" => Real,
  "show_median" => Bool,
  "range" => Real,
  "whiskerwidth" => Union{Real,Symbol},
  "show_outliers" => Bool,

  # Density Specific
  "npoints" => Integer,

  # HeatMap Specific
  "interpolate" => Bool,

  # Contour and 2D density Specific
  "levels" => _Numbers,

  # Hist Specific
  "normalization" => Symbol,
  "bins" => Any,

  # HLines and VLines Specific
  "xmin" => Real,
  "xmax" => Real,
  "ymin" => Real,
  "ymax" => Real,

  # Aes
  "color" => Colors.RGBA,
  "strokecolor" => Colors.RGBA,
  "dodge" => Integer,
  "stack" => Integer,
);

# options that are not meant to go to Makie
# keep these in alphabetical order if making additions
const _internal_geom_options = Symbol[
  :data,
  :geom_name,
  :geographic,
  :sf_crs,
  :legend_geom,
  :imageticks,
  :inherit_aes,
  :jitter_height, :jitter_width,
  :key_glyph,
  :arrow, :curve,
  :lower,
  :method,
  :na_rm, :nudge_x, :nudge_y,
  :outside,
  :position, :dodge_width, :dodge_preserve, :dodge_padding, :position_reverse, :__width, :stack_vjust, :just, :scales, :side, :quantiles, :outlier_alpha, :calculated_aes, :position_jitter_height, :position_jitter_width, :quasirandom_width, :beeswarm_spacing, :seed,
  :facet_cols, :visual, :stat_options, :axis_options, :makie_options,
  :data_range, :data_resolution, :merge_groups, :default_fill, :value_axis, :optional, :stack_rows,
  :show_legend,
  :intercept, :slope, :sample, :se, :level, :span,
  :upper,
  :x, :x1, :x2,
  :xend,
  :xintercept,
  :xmax,
  :xmin,
  :y, :y1, :y2,
  :yend,
  :yintercept,
  :ymax,
  :ymin,
  :group, :facet
]

# aesthetics that should not be treated as categorical variables

const _verbatim_aes = [:label, :text]
verbatim(x::Union{Makie.LaTeXString,Makie.RichText}) = x
verbatim(x) = string(x)
