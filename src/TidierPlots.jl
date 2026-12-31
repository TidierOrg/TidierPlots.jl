module TidierPlots

# CairoMakie, the default backend for Makie
using CairoMakie

# DataFrames are the main supported data type
using DataFrames

# to reexport the Makie default themes
using Reexport

# Needed for color scales to work correctly
using Colors
using ColorSchemes
using FixedPointNumbers

# Needed for label functions
using Format
using Dates

# For handling categorical data types
using CategoricalArrays
using PooledArrays

# Data manipulation, expression parsing
using TidierData

# for geom_smooth fits
using GLM
using Loess

# for the geometries of geom_sf
import GeoInterface

using KernelDensity

# for size scales
using Statistics

# for confidence bands, quantile plots and jitter
using Distributions: Distributions, FDist, Normal, TDist
using LinearAlgebra: I, Symmetric, cholesky, dot, norm, pinv, rank, tr
using Random

# for tests
using TestItems

include("structs.jl")

include("addplots.jl")
include("after_stat.jl")
include("aes.jl")
include("attributes.jl")
include("broadcasting.jl")
include("convert.jl")
include("coords.jl")
include("bend.jl")
include("coord_options.jl")
include("cut.jl")
include("data.jl")
include("programming.jl")
include("polar.jl")
include("contours.jl")
include("dates.jl")
include("density.jl")
include("draw.jl")
include("draw_key.jl")
include("extract_aes.jl")
include("labellers.jl")
include("facets.jl")
include("facet_layout.jl")
include("geom.jl")
include("ggplot.jl")
include("ggsave.jl")
include("labs.jl")
include("lims.jl")
include("guides.jl")
include("axis_guides.jl")
include("boxes.jl")
include("label_functions.jl")
include("orientation.jl")
include("legend.jl")
include("patchwork.jl")
include("positions.jl")
include("themes.jl")
include("show.jl")
include("stats.jl")
include("text.jl")
include("util.jl")
include("weights.jl")

include("shapes.jl")
include("scales/aesthetic.jl")
include("scales/alpha.jl")
include("scales/colour.jl")
include("scales/custom.jl")
include("scales/gradient.jl")
include("scales/linetype.jl")
include("scales/linewidth.jl")
include("scales/numeric.jl")
include("scales/discrete.jl")
include("scales/date.jl")
include("scales/shape.jl")
include("scales/manual.jl")
include("scales/size.jl")

include("geoms/geom_template.jl")

include("geoms/geom_bar.jl")
include("geoms/geom_boxplot.jl")
include("geoms/geom_density.jl")
include("geoms/geom_errorbar.jl")
include("geoms/geom_hvline.jl")
include("geoms/geom_hist.jl")
include("geoms/geom_path.jl")
include("geoms/geom_point.jl")
include("geoms/geom_smooth.jl")
include("geoms/geom_rainclouds.jl")
include("geoms/geom_text.jl")
include("geoms/geom_tile.jl")
include("geoms/geom_raster.jl")
include("geoms/geom_violin.jl")
include("geoms/geom_density_2d.jl")
include("geoms/geom_contour.jl")
include("geoms/geom_jitter.jl")
include("geoms/geom_quasirandom.jl")
include("geoms/geom_segment.jl")
include("paths.jl")
include("geoms/geom_area.jl")
include("geoms/geom_ribbon.jl")
include("geoms/geom_linerange.jl")
include("geoms/geom_pointrange.jl")
include("geoms/geom_polygon.jl")
include("geoms/geom_rect.jl")
include("geoms/geom_abline.jl")
include("geoms/geom_rug.jl")
include("geoms/geom_crossbar.jl")
include("geoms/geom_count.jl")
include("geoms/geom_qq.jl")
include("geoms/geom_ecdf.jl")
include("geoms/geom_bin_2d.jl")
include("geoms/geom_sf.jl")
include("geoms/geom_hex.jl")
include("geoms/geom_quantile.jl")
include("geoms/geom_beeswarm.jl")
include("geoms/geom_dotplot.jl")
include("geoms/geom_arrows.jl")
include("geoms/geom_span.jl")
include("geoms/geom_stem.jl")
include("geoms/geom_waterfall.jl")
include("geoms/geom_voronoi.jl")

include("layer_stats.jl")
include("summaries.jl")
include("ellipse.jl")
include("small_stats.jl")
include("extending.jl")
include("functions.jl")
include("annotations.jl")
include("maps.jl")
include("sf.jl")

# theming

@reexport using Makie: theme, theme_black, theme_dark, theme_ggplot2, theme_light, theme_minimal
export theme_gray, theme_grey, theme_bw, theme_linedraw, theme_classic, theme_void, theme_test
export element_text, element_line, element_rect, element_blank, element_geom, rel, margin, margin_auto
export get_theme, set_theme, update_theme, replace_theme, theme_get, theme_set, theme_update, theme_replace
export theme_sub_axis, theme_sub_axis_x, theme_sub_axis_y, theme_sub_axis_top, theme_sub_axis_bottom, theme_sub_axis_left, theme_sub_axis_right
export theme_sub_legend, theme_sub_panel, theme_sub_plot, theme_sub_strip

# functions

export draw_ggplot, ggplot, ggsave
export cut_interval, cut_number, cut_width, resolution
export penguins_data, mpg_data, diamonds_data, economics_data, economics_long_data, faithfuld_data, luv_colours_data
export midwest_data, msleep_data, presidential_data, seals_data, txhousing_data
export fortify, autoplot, autolayer, layer_data, get_layer_data, get_panel_scales, qplot
export is_ggplot, is_layer, is_mapping, is_theme, is_facet, is_coord
export stat_template
export coord_sf, stat_sf_coordinates, geom_sf_text, geom_sf_label
export last_plot, get_last_plot, set_last_plot
export TidierPlots_set
export @aes, @es, aes, after_stat, after_scale, stage, from_theme
export geom_template
export plot_layout

# geoms

export geom_bar
export geom_col
export geom_histogram
export geom_point
export geom_path
export geom_line
export geom_step
export geom_smooth
export geom_errorbar
export geom_errorbarh
export geom_violin
export geom_boxplot
export geom_tile
export geom_raster
export geom_text
export geom_label
export geom_density
export geom_hline
export geom_vline
export geom_rainclouds
export geom_contour
export geom_contour_filled
export geom_density_2d
export geom_density_2d_filled
export geom_density2d
export geom_density2d_filled
export geom_jitter
export geom_quasirandom
export geom_segment
export geom_curve, geom_spoke, arrow
export geom_area
export geom_ribbon
export geom_linerange
export geom_pointrange
export geom_polygon
export geom_rect
export geom_abline
export geom_rug
export geom_crossbar
export geom_count
export geom_qq, geom_qq_line
export geom_freqpoly
export geom_bin_2d, geom_bin2d
export stat_identity, stat_count, stat_bin, stat_density, stat_boxplot, stat_ydensity, stat_smooth, stat_quantile, stat_sum
export stat_qq, stat_qq_line, stat_ecdf, stat_unique, stat_bin_2d, stat_bin2d, stat_bin_hex, stat_binhex
export stat_summary, stat_summary_bin, stat_summary_2d, stat_summary2d, stat_summary_hex
export mean_se, mean_cl_normal, mean_cl_boot, mean_sdl, median_hilow
export vars, @vars
export label_value, label_both, label_context, label_wrap_gen, as_labeller, labeller
export coord_transform
export coord_radial, guide_axis_theta
export geom_map, map_data, coord_map, coord_quickmap
export annotate, annotation_custom, annotation_raster, annotation_logticks, annotation_map, annotation_borders
export geom_function, stat_function
export stat_ellipse, stat_manual, stat_connect, stat_align
export stat_contour, stat_contour_filled, stat_density_2d, stat_density2d, stat_density_2d_filled, stat_density2d_filled
export geom_sf
export geom_hex
export geom_quantile
export geom_beeswarm
export geom_dotplot
export geom_arrows, geom_bracket
export geom_hspan, geom_vspan
export geom_stem, geom_pointline
export geom_waterfall
export geom_voronoi
export geom_blank
export geom_ecdf

# positions

export position_dodge, position_dodge2, position_jitterdodge, position_fill, position_identity, position_jitter, position_nudge, position_quasirandom, position_stack

# coordinate systems

export coord_cartesian, coord_equal, coord_fixed, coord_flip, coord_polar

# keys in legends

export draw_key_point, draw_key_path, draw_key_line, draw_key_rect, draw_key_polygon, draw_key_vline, draw_key_abline
export draw_key_timeseries, draw_key_smooth, draw_key_linerange, draw_key_pointrange, draw_key_boxplot
export draw_key_text, draw_key_label, draw_key_blank

# facetting

export facet_wrap, facet_grid, facet_null

# scales

export labs, xlab, ylab, ggtitle, get_labs, get_alt_text, lims, xlim, ylim, expand_limits, expansion, c, guides
export guide_legend, guide_bins, guide_colorbar, guide_colourbar, guide_colorsteps, guide_coloursteps, guide_none, guide_custom
export guide_axis, guide_axis_logticks

# formulas for geom_smooth

export @formula
export label_bytes, label_currency, label_comma, label_date, label_log, label_number, label_ordinal, label_percent, label_pvalue, label_scientific, label_wrap
export scale_x_continuous, scale_y_continuous, scale_x_binned, scale_y_binned
export scale_x_discrete, scale_y_discrete
export scale_x_date, scale_y_date, scale_x_datetime, scale_y_datetime, scale_x_time, scale_y_time
export scale_x_log10, scale_y_log10, scale_x_log2, scale_y_log2, scale_x_log, scale_y_log
export scale_x_logit, scale_y_logit
export scale_x_pseudolog10, scale_y_pseudolog10, scale_x_symlog10, scale_y_symlog10
export scale_x_reverse, scale_y_reverse, scale_x_sqrt, scale_y_sqrt
export scale_colour_continuous, scale_colour_discrete, scale_colour_manual, scale_colour_binned
export scale_color_continuous, scale_color_discrete, scale_color_manual, scale_color_binned
export scale_fill_continuous, scale_fill_discrete, scale_fill_manual, scale_fill_binned
export scale_alpha, scale_alpha_continuous, scale_alpha_binned, scale_alpha_discrete
export scale_size, scale_size_continuous, scale_size_binned, scale_size_discrete, scale_size_area, scale_radius
export scale_shape, scale_shape_discrete, scale_shape_binned
export scale_linewidth_continuous, scale_linewidth_binned, scale_linewidth_discrete
export scale_shape_manual, scale_size_manual, scale_linewidth_manual, scale_alpha_manual, scale_discrete_manual
export scale_color_identity, scale_colour_identity, scale_fill_identity, scale_shape_identity
export scale_linetype_identity, scale_size_identity, scale_linewidth_identity, scale_alpha_identity
export scale_linetype, scale_linetype_manual
export scale_custom
export scale_linewidth

# example data

using Parquet2

# default options

const plot_log = Ref{Bool}(true)
const plot_show = Ref{Bool}(true)
const plot_pluto = Ref{Bool}(true)
const verbose = Ref{Bool}(false)

include("docs.jl")
include("precompile.jl")

@testitem "TidierPlots options" begin
    @test_throws ArgumentError TidierPlots_set("na", true)
end

end
