# Reference

The topics and most of the examples are the same as in the [reference of ggplot2](https://ggplot2.tidyverse.org/reference/index.html). [Differences from ggplot2](../differences.md) has a list of what is not available.

## Plot basics

All plots begin with a call to `ggplot()`, supplying default data and aesthetic mappings, specified by `aes()` or `@aes()`. You then add layers, scales, coords and facets with `+`. To save a plot to disk, use `ggsave()`.

| Topic | Functions |
|:--|:--|
| [Create a new ggplot](ggplot.md) | [`ggplot`](@ref ggplot) |
| [Construct aesthetic mappings](aes.md) | [`aes`](@ref aes) [`@aes`](aes.md) [`@es`](aes.md) |
| [Add components to a plot](gg-add.md) |  |
| [Save a plot](ggsave.md) | [`ggsave`](@ref ggsave) |
| [Quick plot](qplot.md) | [`qplot`](@ref qplot) |
| [Arrange plots](plot_layout.md) | [`plot_layout`](@ref plot_layout) |

## Geoms

A layer combines data, aesthetic mapping, a geom (geometric object), a stat (statistical transformation), and a position adjustment. Typically, you will create layers using a `geom_` function, overriding the default position and stat if needed.

| Topic | Functions |
|:--|:--|
| [Reference lines: horizontal, vertical, and diagonal](geom_abline.md) | [`geom_abline`](@ref geom_abline) [`geom_hline`](@ref geom_hline) [`geom_vline`](@ref geom_vline) |
| [Bar charts](geom_bar.md) | [`geom_bar`](@ref geom_bar) [`geom_col`](@ref geom_col) [`stat_count`](@ref stat_count) |
| [Heatmap of 2d bin counts](geom_bin_2d.md) | [`geom_bin_2d`](@ref geom_bin_2d) [`stat_bin_2d`](@ref stat_bin_2d) |
| [Draw nothing](geom_blank.md) | [`geom_blank`](@ref geom_blank) |
| [A box and whiskers plot (in the style of Tukey)](geom_boxplot.md) | [`geom_boxplot`](@ref geom_boxplot) [`stat_boxplot`](@ref stat_boxplot) |
| [2D contours of a 3D surface](geom_contour.md) | [`geom_contour`](@ref geom_contour) [`stat_contour`](@ref stat_contour) [`stat_contour_filled`](@ref stat_contour_filled) [`geom_contour_filled`](geom_contour.md) |
| [Count overlapping points](geom_count.md) | [`geom_count`](@ref geom_count) [`stat_sum`](@ref stat_sum) |
| [Smoothed density estimates](geom_density.md) | [`geom_density`](@ref geom_density) [`stat_density`](@ref stat_density) |
| [Contours of a 2D density estimate](geom_density_2d.md) | [`geom_density_2d`](@ref geom_density_2d) [`stat_density_2d`](@ref stat_density_2d) [`stat_density_2d_filled`](@ref stat_density_2d_filled) [`geom_density_2d_filled`](geom_density_2d.md) |
| [Dot plot](geom_dotplot.md) | [`geom_dotplot`](@ref geom_dotplot) |
| [Draw a function as a continuous curve](geom_function.md) | [`geom_function`](@ref geom_function) [`stat_function`](geom_function.md) |
| [Hexagonal heatmap of 2d bin counts](geom_hex.md) | [`geom_hex`](@ref geom_hex) [`stat_bin_hex`](@ref stat_bin_hex) |
| [Histograms and frequency polygons](geom_histogram.md) | [`geom_histogram`](@ref geom_histogram) [`geom_freqpoly`](@ref geom_freqpoly) [`stat_bin`](@ref stat_bin) |
| [Jittered points](geom_jitter.md) | [`geom_jitter`](@ref geom_jitter) |
| [Vertical intervals: lines, crossbars & errorbars](geom_linerange.md) | [`geom_linerange`](@ref geom_linerange) [`geom_pointrange`](@ref geom_pointrange) [`geom_errorbar`](@ref geom_errorbar) [`geom_crossbar`](@ref geom_crossbar) |
| [Horizontal error bars](geom_errorbarh.md) | [`geom_errorbarh`](@ref geom_errorbarh) |
| [Polygons from a reference map](geom_map.md) | [`geom_map`](@ref geom_map) |
| [Connect observations](geom_path.md) | [`geom_path`](@ref geom_path) [`geom_line`](@ref geom_line) [`geom_step`](@ref geom_step) |
| [Points](geom_point.md) | [`geom_point`](@ref geom_point) |
| [Polygons](geom_polygon.md) | [`geom_polygon`](@ref geom_polygon) |
| [A quantile-quantile plot](geom_qq.md) | [`geom_qq`](@ref geom_qq) [`stat_qq`](@ref stat_qq) [`stat_qq_line`](@ref stat_qq_line) [`geom_qq_line`](geom_qq.md) |
| [Quantile regression](geom_quantile.md) | [`geom_quantile`](@ref geom_quantile) [`stat_quantile`](@ref stat_quantile) |
| [Ribbons and area plots](geom_ribbon.md) | [`geom_ribbon`](@ref geom_ribbon) [`geom_area`](@ref geom_area) |
| [Rug plots in the margins](geom_rug.md) | [`geom_rug`](@ref geom_rug) |
| [Line segments and curves](geom_segment.md) | [`geom_segment`](@ref geom_segment) [`geom_curve`](@ref geom_curve) [`arrow`](@ref arrow) |
| [Smoothed conditional means](geom_smooth.md) | [`geom_smooth`](@ref geom_smooth) [`stat_smooth`](@ref stat_smooth) |
| [Line segments parameterised by location, direction and distance](geom_spoke.md) | [`geom_spoke`](@ref geom_spoke) |
| [Text](geom_text.md) | [`geom_text`](@ref geom_text) [`geom_label`](@ref geom_label) |
| [Rectangles](geom_tile.md) | [`geom_raster`](@ref geom_raster) [`geom_rect`](@ref geom_rect) [`geom_tile`](@ref geom_tile) |
| [Violin plot](geom_violin.md) | [`geom_violin`](@ref geom_violin) [`stat_ydensity`](@ref stat_ydensity) |
| [Visualise sf objects](ggsf.md) | [`geom_sf`](@ref geom_sf) [`stat_sf_coordinates`](@ref stat_sf_coordinates) [`coord_sf`](@ref coord_sf) [`geom_sf_text`](ggsf.md) [`geom_sf_label`](ggsf.md) |

## Geoms that ggplot2 does not have

These are from Makie, or from extensions of ggplot2.

| Topic | Functions |
|:--|:--|
| [Arrows and brackets](geom_arrows.md) | [`geom_arrows`](@ref geom_arrows) [`geom_bracket`](@ref geom_bracket) |
| [Shaded bands](geom_hspan.md) | [`geom_hspan`](@ref geom_hspan) [`geom_vspan`](@ref geom_vspan) |
| [Beeswarms](geom_quasirandom.md) | [`geom_quasirandom`](@ref geom_quasirandom) [`geom_beeswarm`](@ref geom_beeswarm) [`position_quasirandom`](@ref position_quasirandom) |
| [Raincloud plots](geom_rainclouds.md) | [`geom_rainclouds`](@ref geom_rainclouds) |
| [Stems, and points with lines](geom_stem.md) | [`geom_stem`](@ref geom_stem) [`geom_pointline`](@ref geom_pointline) |
| [Voronoi diagrams](geom_voronoi.md) | [`geom_voronoi`](@ref geom_voronoi) |
| [Waterfall charts](geom_waterfall.md) | [`geom_waterfall`](@ref geom_waterfall) |

## Stats

A handful of layers are more easily specified with a `stat_` function, drawing attention to the statistical transformation rather than the visual appearance. The computed variables can be mapped using `after_stat()`.

| Topic | Functions |
|:--|:--|
| [Compute empirical cumulative distribution](stat_ecdf.md) | [`geom_ecdf`](@ref geom_ecdf) [`stat_ecdf`](@ref stat_ecdf) |
| [Compute normal data ellipses](stat_ellipse.md) | [`stat_ellipse`](@ref stat_ellipse) |
| [Draw a function](stat_function.md) |  |
| [Leave data as is](stat_identity.md) | [`stat_identity`](@ref stat_identity) [`stat_align`](@ref stat_align) |
| [Bin and summarise in 2d (rectangle & hexagons)](stat_summary_2d.md) | [`stat_summary_2d`](@ref stat_summary_2d) [`stat_summary_hex`](@ref stat_summary_hex) |
| [Summarise y values at unique/binned x](stat_summary.md) | [`stat_summary`](@ref stat_summary) [`stat_summary_bin`](@ref stat_summary_bin) |
| [Remove duplicates](stat_unique.md) | [`stat_unique`](@ref stat_unique) |
| [Manually compute transformations](stat_manual.md) | [`stat_manual`](@ref stat_manual) |
| [Connect observations](stat_connect.md) | [`stat_connect`](@ref stat_connect) |
| [Control aesthetic evaluation](aes_eval.md) | [`after_stat`](@ref after_stat) [`after_scale`](@ref after_scale) [`stage`](@ref stage) [`from_theme`](@ref from_theme) |

## Position adjustment

All layers have a position adjustment that resolves overlapping geoms. Override the default by using the `position` argument to the `geom_` or `stat_` function.

| Topic | Functions |
|:--|:--|
| [Dodge overlapping objects side-to-side](position_dodge.md) | [`position_dodge`](@ref position_dodge) [`position_dodge2`](position_dodge.md) |
| [Don't adjust position](position_identity.md) | [`position_identity`](@ref position_identity) |
| [Jitter points to avoid overplotting](position_jitter.md) | [`position_jitter`](@ref position_jitter) |
| [Simultaneously dodge and jitter](position_jitterdodge.md) | [`position_jitterdodge`](@ref position_jitterdodge) |
| [Nudge points a fixed distance](position_nudge.md) | [`position_nudge`](@ref position_nudge) |
| [Stack overlapping objects on top of each another](position_stack.md) | [`position_stack`](@ref position_stack) [`position_fill`](position_stack.md) |

## Annotations

Annotations are a special type of layer that don't inherit global settings from the plot. They are used to add fixed reference data to plots. For reference lines, see [`geom_hline`](@ref), [`geom_vline`](@ref) and [`geom_abline`](@ref).

| Topic | Functions |
|:--|:--|
| [Create an annotation layer](annotate.md) | [`annotate`](@ref annotate) |
| [Annotation: Custom content](annotation_custom.md) | [`annotation_custom`](@ref annotation_custom) |
| [Annotation: log tick marks](annotation_logticks.md) | [`annotation_logticks`](@ref annotation_logticks) |
| [Annotation: a map](annotation_map.md) | [`annotation_map`](@ref annotation_map) |
| [Annotation: high-performance rectangular tiling](annotation_raster.md) | [`annotation_raster`](@ref annotation_raster) |
| [Create a layer of map borders](annotation_borders.md) | [`annotation_borders`](@ref annotation_borders) |

## Aesthetics

The following topics give a broad overview of some of the ways you can use each aesthetic.

| Topic | Functions |
|:--|:--|
| [Colour related aesthetics: colour, fill, and alpha](aes_colour_fill_alpha.md) |  |
| [Aesthetics: grouping](aes_group_order.md) |  |
| [Differentiation related aesthetics: linetype, size, shape](aes_linetype_size_shape.md) |  |
| [Position related aesthetics: x, y, xmin, xmax, ymin, ymax, xend, yend](aes_position.md) |  |

## Scales

Scales control the details of how data values are translated to visual properties. Override the default scales to tweak details like the axis labels or legend keys, or to use a completely different translation from data to aesthetic. `labs()` and `lims()` are convenient helpers for the most common adjustments to the labels and limits.

| Topic | Functions |
|:--|:--|
| [Modify axis, legend, and plot labels](labs.md) | [`labs`](@ref labs) [`get_labs`](@ref get_labs) [`xlab`](labs.md) [`ylab`](labs.md) [`ggtitle`](labs.md) |
| [Set scale limits](lims.md) | [`lims`](@ref lims) [`xlim`](lims.md) [`ylim`](lims.md) |
| [Expand the plot limits, using data](expand_limits.md) | [`expand_limits`](@ref expand_limits) |
| [Generate expansion vector for scales](expansion.md) | [`expansion`](@ref expansion) |
| [Labels for axes and legends](label_number.md) | [`label_number`](@ref label_number) [`label_comma`](@ref label_comma) [`label_percent`](@ref label_percent) [`label_currency`](@ref label_currency) [`label_date`](@ref label_date) [`label_log`](@ref label_log) [`label_scientific`](@ref label_scientific) [`label_ordinal`](@ref label_ordinal) [`label_bytes`](@ref label_bytes) [`label_pvalue`](@ref label_pvalue) [`label_wrap`](@ref label_wrap) |
| [Alpha transparency scales](scale_alpha.md) | [`scale_alpha`](@ref scale_alpha) [`scale_alpha_binned`](scale_alpha.md) [`scale_alpha_continuous`](scale_alpha.md) [`scale_alpha_discrete`](scale_alpha.md) |
| [Positional scales for binning continuous data (x & y)](scale_binned.md) | [`scale_x_binned`](@ref scale_x_binned) [`scale_y_binned`](scale_binned.md) |
| [Sequential, diverging and qualitative colour scales from ColorBrewer](scale_brewer.md) | [`scale_color_brewer`](@ref scale_color_brewer) [`scale_colour_brewer`](scale_brewer.md) [`scale_fill_brewer`](scale_brewer.md) [`scale_colour_distiller`](scale_brewer.md) [`scale_fill_distiller`](scale_brewer.md) [`scale_colour_fermenter`](scale_brewer.md) [`scale_fill_fermenter`](scale_brewer.md) |
| [Continuous and binned colour scales](scale_colour_continuous.md) | [`scale_color_continuous`](@ref scale_color_continuous) [`scale_colour_continuous`](scale_colour_continuous.md) [`scale_fill_continuous`](scale_colour_continuous.md) [`scale_colour_binned`](scale_colour_continuous.md) [`scale_fill_binned`](scale_colour_continuous.md) |
| [Discrete colour scales](scale_colour_discrete.md) | [`scale_color_discrete`](@ref scale_color_discrete) [`scale_colour_discrete`](scale_colour_discrete.md) [`scale_fill_discrete`](scale_colour_discrete.md) |
| [Position scales for continuous data (x & y)](scale_continuous.md) | [`scale_x_continuous`](@ref scale_x_continuous) [`scale_y_continuous`](scale_continuous.md) [`scale_x_log`](scale_continuous.md) [`scale_x_log2`](scale_continuous.md) [`scale_x_log10`](scale_continuous.md) [`scale_x_logit`](scale_continuous.md) [`scale_x_pseudolog10`](scale_continuous.md) [`scale_x_symlog10`](scale_continuous.md) [`scale_x_reverse`](scale_continuous.md) [`scale_x_sqrt`](scale_continuous.md) [`scale_y_log`](scale_continuous.md) [`scale_y_log2`](scale_continuous.md) [`scale_y_log10`](scale_continuous.md) [`scale_y_logit`](scale_continuous.md) [`scale_y_pseudolog10`](scale_continuous.md) [`scale_y_symlog10`](scale_continuous.md) [`scale_y_reverse`](scale_continuous.md) [`scale_y_sqrt`](scale_continuous.md) |
| [Position scales for date/time data](scale_date.md) | [`scale_x_date`](@ref scale_x_date) [`scale_color_date`](@ref scale_color_date) [`scale_y_date`](scale_date.md) [`scale_x_datetime`](scale_date.md) [`scale_x_time`](scale_date.md) [`scale_y_datetime`](scale_date.md) [`scale_y_time`](scale_date.md) [`scale_colour_date`](scale_date.md) [`scale_fill_date`](scale_date.md) [`scale_colour_datetime`](scale_date.md) [`scale_fill_datetime`](scale_date.md) [`scale_alpha_date`](scale_date.md) [`scale_alpha_datetime`](scale_date.md) [`scale_size_date`](scale_date.md) [`scale_size_datetime`](scale_date.md) |
| [Position scales for discrete data](scale_discrete.md) | [`scale_x_discrete`](@ref scale_x_discrete) [`scale_y_discrete`](scale_discrete.md) |
| [Gradient colour scales](scale_gradient.md) | [`scale_color_gradient`](@ref scale_color_gradient) [`scale_colour_gradient`](scale_gradient.md) [`scale_fill_gradient`](scale_gradient.md) [`scale_colour_gradient2`](scale_gradient.md) [`scale_fill_gradient2`](scale_gradient.md) [`scale_colour_gradientn`](scale_gradient.md) [`scale_fill_gradientn`](scale_gradient.md) [`scale_colour_steps`](scale_gradient.md) [`scale_fill_steps`](scale_gradient.md) [`scale_colour_steps2`](scale_gradient.md) [`scale_fill_steps2`](scale_gradient.md) [`scale_colour_stepsn`](scale_gradient.md) [`scale_fill_stepsn`](scale_gradient.md) |
| [Sequential grey colour scales](scale_grey.md) | [`scale_color_hue`](@ref scale_color_hue) [`scale_colour_hue`](scale_grey.md) [`scale_fill_hue`](scale_grey.md) [`scale_colour_grey`](scale_grey.md) [`scale_fill_grey`](scale_grey.md) |
| [Evenly spaced colours for discrete data](scale_hue.md) |  |
| [Use values without scaling](scale_identity.md) | [`scale_color_identity`](@ref scale_color_identity) [`scale_colour_identity`](scale_identity.md) [`scale_fill_identity`](scale_identity.md) [`scale_alpha_identity`](scale_identity.md) [`scale_size_identity`](scale_identity.md) [`scale_shape_identity`](scale_identity.md) [`scale_linetype_identity`](scale_identity.md) [`scale_linewidth_identity`](scale_identity.md) |
| [Scale for line patterns](scale_linetype.md) | [`scale_linetype`](@ref scale_linetype) |
| [Scales for line width](scale_linewidth.md) | [`scale_linewidth`](@ref scale_linewidth) [`scale_linewidth_binned`](scale_linewidth.md) [`scale_linewidth_continuous`](scale_linewidth.md) [`scale_linewidth_discrete`](scale_linewidth.md) |
| [Create your own discrete scale](scale_manual.md) | [`scale_color_manual`](@ref scale_color_manual) [`scale_discrete_manual`](@ref scale_discrete_manual) [`scale_colour_manual`](scale_manual.md) [`scale_fill_manual`](scale_manual.md) [`scale_alpha_manual`](scale_manual.md) [`scale_size_manual`](scale_manual.md) [`scale_shape_manual`](scale_manual.md) [`scale_linetype_manual`](scale_manual.md) [`scale_linewidth_manual`](scale_manual.md) |
| [Scales for shapes, aka glyphs](scale_shape.md) | [`scale_shape`](@ref scale_shape) [`scale_shape_binned`](scale_shape.md) [`scale_shape_discrete`](scale_shape.md) |
| [Scales for area or radius](scale_size.md) | [`scale_size`](@ref scale_size) [`scale_radius`](scale_size.md) [`scale_size_area`](scale_size.md) [`scale_size_binned`](scale_size.md) [`scale_size_continuous`](scale_size.md) [`scale_size_discrete`](scale_size.md) |
| [Binned gradient colour scales](scale_steps.md) |  |
| [Viridis colour scales](scale_viridis.md) | [`scale_color_viridis_c`](@ref scale_color_viridis_c) [`scale_colour_viridis_c`](scale_viridis.md) [`scale_fill_viridis_c`](scale_viridis.md) [`scale_colour_viridis_d`](scale_viridis.md) [`scale_fill_viridis_d`](scale_viridis.md) [`scale_colour_viridis_b`](scale_viridis.md) [`scale_fill_viridis_b`](scale_viridis.md) |
| [Scales from a function](scale_custom.md) | [`scale_custom`](@ref scale_custom) |
| [Extract alt text from a plot](get_alt_text.md) | [`get_alt_text`](@ref get_alt_text) |

## Guides: axes and legends

The guides (the axes and legends) help readers interpret your plots. Guides are mostly controlled via the scale (e.g. with the `limits`, `breaks`, and `labels` arguments), but sometimes you will need additional control over guide appearance. Use `guides()` or the `guide` argument to individual scales along with `guide_*()` functions.

| Topic | Functions |
|:--|:--|
| [Key glyphs for legends](draw_key.md) | [`draw_key_point`](@ref draw_key_point) [`draw_key_abline`](draw_key.md) [`draw_key_blank`](draw_key.md) [`draw_key_boxplot`](draw_key.md) [`draw_key_label`](draw_key.md) [`draw_key_line`](draw_key.md) [`draw_key_linerange`](draw_key.md) [`draw_key_path`](draw_key.md) [`draw_key_pointrange`](draw_key.md) [`draw_key_polygon`](draw_key.md) [`draw_key_rect`](draw_key.md) [`draw_key_smooth`](draw_key.md) [`draw_key_text`](draw_key.md) [`draw_key_timeseries`](draw_key.md) [`draw_key_vline`](draw_key.md) |
| [Continuous colour bar guide](guide_colourbar.md) | [`guide_colorbar`](@ref guide_colorbar) [`guide_colourbar`](guide_colourbar.md) [`guide_coloursteps`](guide_colourbar.md) |
| [Legend guide](guide_legend.md) | [`guide_none`](@ref guide_none) |
| [Axis guide](guide_axis.md) | [`guide_axis`](@ref guide_axis) [`guide_axis_logticks`](guide_axis.md) |
| [Axis with logarithmic tick marks](guide_axis_logticks.md) |  |
| [Angle axis guide](guide_axis_theta.md) | [`guide_axis_theta`](@ref guide_axis_theta) |
| [A binned version of `guide_legend`](guide_bins.md) | [`guide_legend`](@ref guide_legend) [`guide_bins`](guide_bins.md) |
| [Discretized colourbar guide](guide_coloursteps.md) |  |
| [Custom guides](guide_custom.md) | [`guide_custom`](@ref guide_custom) |
| [Set guides for each scale](guides.md) | [`guides`](@ref guides) |

## Facetting

Facetting generates small multiples, each displaying a different subset of the data. Facets are an alternative to aesthetics for displaying additional discrete variables.

| Topic | Functions |
|:--|:--|
| [Lay out panels in a grid](facet_grid.md) | [`facet_grid`](@ref facet_grid) |
| [Wrap a 1d ribbon of panels into 2d](facet_wrap.md) | [`facet_wrap`](@ref facet_wrap) [`facet_null`](@ref facet_null) |
| [Quote faceting variables](vars.md) | [`vars`](@ref vars) [`@vars`](vars.md) |

## Labels

These functions provide a flexible toolkit for controlling the display of the "strip" labels on facets.

| Topic | Functions |
|:--|:--|
| [Construct labelling specification](labeller.md) | [`labeller`](@ref labeller) [`as_labeller`](@ref as_labeller) |
| [Useful labeller functions](labellers.md) | [`label_value`](@ref label_value) [`label_wrap_gen`](@ref label_wrap_gen) [`label_both`](labellers.md) [`label_context`](labellers.md) |

## Coordinate systems

The coordinate system determines how the `x` and `y` aesthetics combine to position elements in the plot. The default coordinate system is Cartesian (`coord_cartesian()`). For maps, see also [`coord_sf`](@ref).

| Topic | Functions |
|:--|:--|
| [Cartesian coordinates](coord_cartesian.md) | [`coord_cartesian`](@ref coord_cartesian) |
| [Cartesian coordinates with fixed "aspect ratio"](coord_fixed.md) | [`coord_fixed`](@ref coord_fixed) [`coord_equal`](coord_fixed.md) |
| [Cartesian coordinates with x and y flipped](coord_flip.md) | [`coord_flip`](@ref coord_flip) |
| [Map projections](coord_map.md) | [`coord_map`](@ref coord_map) [`coord_quickmap`](@ref coord_quickmap) |
| [Polar coordinates](coord_radial.md) | [`coord_polar`](@ref coord_polar) [`coord_radial`](@ref coord_radial) |
| [Transformed Cartesian coordinate system](coord_transform.md) | [`coord_transform`](@ref coord_transform) |

## Themes

Themes control the display of all non-data elements of the plot. You can override all settings with a complete theme like `theme_bw()`, or choose to tweak individual settings by using `theme()` and the `element_` functions. Use `theme_set()` to modify the active theme, affecting all future plots.

| Topic | Functions |
|:--|:--|
| [Modify components of a theme](theme.md) | [`theme`](@ref TidierPlots.theme) |
| [Complete themes](ggtheme.md) | [`theme_gray`](@ref theme_gray) [`theme_grey`](ggtheme.md) [`theme_bw`](ggtheme.md) [`theme_linedraw`](ggtheme.md) [`theme_classic`](ggtheme.md) [`theme_void`](ggtheme.md) [`theme_test`](ggtheme.md) [`theme_light`](ggtheme.md) [`theme_dark`](ggtheme.md) [`theme_minimal`](ggtheme.md) [`theme_black`](ggtheme.md) |
| [Get, set, and modify the active theme](get_theme.md) | [`get_theme`](@ref get_theme) [`set_theme`](get_theme.md) [`update_theme`](get_theme.md) [`replace_theme`](get_theme.md) [`theme_get`](get_theme.md) [`theme_set`](get_theme.md) [`theme_update`](get_theme.md) [`theme_replace`](get_theme.md) |
| [Shortcuts for theme settings](subtheme.md) | [`theme_sub_axis`](@ref theme_sub_axis) [`theme_sub_axis_x`](subtheme.md) [`theme_sub_axis_y`](subtheme.md) [`theme_sub_axis_top`](subtheme.md) [`theme_sub_axis_bottom`](subtheme.md) [`theme_sub_axis_left`](subtheme.md) [`theme_sub_axis_right`](subtheme.md) [`theme_sub_legend`](subtheme.md) [`theme_sub_panel`](subtheme.md) [`theme_sub_plot`](subtheme.md) [`theme_sub_strip`](subtheme.md) |
| [Theme elements](element.md) | [`element_text`](@ref element_text) [`rel`](@ref rel) [`margin`](@ref margin) [`element_blank`](element.md) [`element_geom`](element.md) [`element_line`](element.md) [`element_rect`](element.md) [`margin_auto`](element.md) |

## Programming with TidierPlots

These functions help you to write functions and loops that generate plots for you.

| Topic | Functions |
|:--|:--|
| [Information about a plot](layer_data.md) | [`layer_data`](@ref layer_data) [`get_panel_scales`](@ref get_panel_scales) [`last_plot`](@ref last_plot) [`is_ggplot`](@ref is_ggplot) [`get_layer_data`](layer_data.md) [`get_last_plot`](layer_data.md) [`set_last_plot`](layer_data.md) [`is_layer`](layer_data.md) [`is_mapping`](layer_data.md) [`is_theme`](layer_data.md) [`is_facet`](layer_data.md) [`is_coord`](layer_data.md) |
| [Explicitly draw plot](print.ggplot.md) | [`draw_ggplot`](@ref draw_ggplot) [`TidierPlots_set`](@ref TidierPlots_set) |

## Extending TidierPlots

To create your own geoms and stats, start by reading [Extending TidierPlots](../extending.md).

| Topic | Functions |
|:--|:--|
| [New geoms and statistics](geom_template.md) | [`geom_template`](@ref geom_template) [`stat_template`](@ref stat_template) |

## Vector helpers

A handful of helpers that are useful for creating visualisations.

| Topic | Functions |
|:--|:--|
| [Discretise numeric data into categorical](cut_interval.md) | [`cut_interval`](@ref cut_interval) [`cut_number`](cut_interval.md) [`cut_width`](cut_interval.md) |
| [Summary functions](mean_se.md) | [`mean_se`](@ref mean_se) [`mean_cl_boot`](@ref mean_cl_boot) [`mean_cl_normal`](@ref mean_cl_normal) [`mean_sdl`](@ref mean_sdl) [`median_hilow`](@ref median_hilow) |
| [Compute the "resolution" of a numeric vector](resolution.md) | [`resolution`](@ref resolution) |
| [Combine values into a vector](c.md) | [`c`](@ref c) |

## Data

The data sets that are used in examples to illustrate various visualisation challenges.

| Topic | Functions |
|:--|:--|
| [Example data](data.md) | [`mpg_data`](@ref mpg_data) [`diamonds_data`](@ref diamonds_data) [`economics_data`](@ref economics_data) [`economics_long_data`](@ref economics_long_data) [`faithfuld_data`](@ref faithfuld_data) [`luv_colours_data`](@ref luv_colours_data) [`midwest_data`](@ref midwest_data) [`msleep_data`](@ref msleep_data) [`penguins_data`](@ref penguins_data) [`presidential_data`](@ref presidential_data) [`seals_data`](@ref seals_data) [`txhousing_data`](@ref txhousing_data) |

## Autoplot and fortify

`autoplot()` lets package authors add default plots for their types, and `fortify()` turns objects into data frames.

| Topic | Functions |
|:--|:--|
| [Plots of other types](autoplot.md) | [`autoplot`](@ref autoplot) [`fortify`](@ref fortify) [`autolayer`](autoplot.md) |
| [Create a data frame of map data](map_data.md) | [`map_data`](@ref map_data) |

## All functions

```@index
Modules = [TidierPlots]
```
