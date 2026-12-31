# TidierPlots.jl updates

## v1.2.1

- The first plot of a session is about four times faster, because typical plots are drawn when the package is installed
- Names with underscores are shown correctly in the documentation

## v1.2.0

- `geom_sf` draws maps from a column of points, lines or polygons that support GeoInterface.jl (#212)
- More geoms (#180): `geom_hex`, `geom_quantile`, `geom_beeswarm`, `geom_arrows`, `geom_bracket`, `geom_hspan`, `geom_vspan`, `geom_stem`, `geom_pointline`, `geom_waterfall`, `geom_voronoi`, `geom_blank`, and `geom_ecdf` (another name for `stat_ecdf`)
- `coord_fixed` with a `ratio` other than 1 takes the limits of the axes into account

Data and aesthetics

- `geom_segment`, `geom_rect` and `geom_polygon` accept calculated aesthetics, such as `@aes(xend = x + 1)` (#236)
- `ggplot()` accepts positional aesthetics, as in `ggplot(df, @aes(x, y))`, and data can be any table, such as a NamedTuple of vectors. Titles show the expression of a calculation, and "count" or "density" for values that a geom calculates (#241)
- All geoms that calculate something use the `weight` aesthetic, and there is a warning for aesthetics that a layer does not use (#230)
- New: `after_scale`, `stage` and `from_theme`, and `after_stat` has the calculated variables of all statistics (#237)
- New: `cut_interval`, `cut_number`, `cut_width` and `resolution` (#262)
- New: the data sets of ggplot2, as functions such as `mpg_data()`, `diamonds_data()` and `economics_data()` (#263)
- New: `layer_data` and `get_panel_scales` show what is drawn, `plot + data` replaces the data of a plot, `fortify`, `autoplot` and `autolayer` can be extended by packages, `qplot`, and functions such as `is_ggplot` (#260)
- New: `stat_template` makes new statistics, functions can be used as the `position` of a layer, `geom_template` has a `key_glyph` for legends, and there is a page about extending TidierPlots in the documentation (#261)
- Vectors of components, and `nothing`, can be added to a plot
- `after_stat(group)` is a number, and calculated variables can be used by all geoms with a `stat`
- Numbers and text can be positional aesthetics, as in `@aes(1, y)`

Scales

- Scales raise an error for arguments that they do not have. The first argument of a scale can be its name, as in `scale_x_continuous("Length")`. Position scales have `transform` (also as text, such as `"log10"`), `minor_breaks`, `oob` ("keep", "censor" or "squish"), a vector of `labels`, functions for `breaks`, and `guide = "none"`. New: `scale_x_binned` and `scale_y_binned` (#244)
- Missing values are grey in color scales, or the `na_value` of the scale. Discrete scales can leave them out with `na_translate = false` (#249)
- Manual scales match `values` to categories by name if they are a `Dict` or pairs, and have `breaks`, `labels` and `limits`. New: `scale_shape_manual`, `scale_size_manual`, `scale_linewidth_manual`, `scale_alpha_manual` and `scale_discrete_manual` (#247)
- Color scales have `breaks`, `n_breaks`, `labels`, `transform` and `oob`, and default palettes. There are more colors for more than 7 categories. The viridis scales have `direction`, `range` and `alpha`. Binned scales have bins that meet at round numbers, and use the whole palette. New: `scale_color_*` and `scale_fill_*` `hue`, `grey`, `identity`, `steps`, `steps2`, `stepsn`, `fermenter` and `viridis_b`, and `identity` scales for the other aesthetics (#248)
- `size`, `linewidth` and `alpha` have a scale and a legend when they are mapped without one, and their legends show round numbers. `scale_size` makes the area of a point follow its value, with sizes from 5 to 20. New: `scale_size_area`, `scale_radius`, `scale_size_binned`, `scale_size_discrete`, `scale_linewidth_binned`, `scale_linewidth_discrete`, `scale_alpha_binned`, `scale_alpha_discrete`, `scale_shape_binned` and `scale_shape(solid = false)` (#250)
- New: `scale_x_discrete` and `scale_y_discrete` choose, order and label the categories on an axis. All layers share the categories of an axis, missing values are a category, and levels that are not in the data are left out unless `drop = false` (#245)
- New: `scale_x_date`, `scale_x_datetime` and `scale_x_time`, also for `y`, with breaks such as `date_breaks = "2 weeks"` and labels such as `date_labels = "%b %d"`. Dates can be mapped to colors and sizes, with `scale_color_date` and others, and axes show times of the day (#246)
- `lims` works for categories and for the other scales, such as `lims(color = ["b", "a"])`, and limits from high to low reverse an axis. New: `xlim`, `ylim`, `expand_limits`, and `expansion(mult, add)` for the `expand` of a scale (#243)
- `labs` has `tag`, `alt`, `alt_insight` and `dictionary`, and `nothing` removes a title. New: `xlab`, `ylab`, `ggtitle`, `get_labs` and `get_alt_text` (#242)
- New: `guide_legend`, `guide_bins`, `guide_colorbar`, `guide_colorsteps`, `guide_none` and `guide_custom`, for `guides` or the `guide` of a scale, with options such as `position`, `nrow`, `reverse`, `order` and `override_aes`. `guides` accepts `colour`, and a legend for numbers shows a few round ones (#251)
- New: `guide_axis`, which rotates, dodges or thins out the labels of an axis, adds minor ticks, or caps its line, and `guide_axis_logticks` (#252)
- Scales of colors, shapes and sizes are shared by all layers of a plot (#216)
- Functions in `scale_custom` can return the names of colors, and axes have room for all categories
- `label_number` and the functions that use it have `accuracy`, and there is `label_comma`

Geoms

- All geoms have `show_legend`, `key_glyph` (with the `draw_key_*` functions) and `na_rm`. Rows with missing positions are left out with a warning, and lines have a gap there (#238)
- Ranges, crossbars, error bars and ribbons with `xmin` and `xmax` are horizontal, all geoms have `orientation = "y"`, and areas and ribbons have an outline with `color` and `outline_type` (#235)
- New: `position_dodge2` and `position_jitterdodge`, and `preserve` and `reverse` of `position_dodge`. Unknown positions are an error (#240)
- Lines, points and text can be stacked, `position_stack` and `position_fill` have `vjust` and `reverse`, bars have `just`, and histograms have `breaks`, a `y` aesthetic, and bins that are equally wide on a transformed scale (#228)
- `geom_density` calculates densities as R does, has `position`, `adjust`, `bw`, `kernel`, `n`, `trim` and `bounds`, works along `y`, has `after_stat` variables such as `count`, and is drawn as a line without a fill by default (#229)
- `geom_violin` ends at the data by default, is white, has `scale`, `trim`, `adjust`, `bw`, `kernel` and `draw_quantiles`, and is horizontal if `y` has the categories (#232)
- `geom_boxplot` is white, and has `notch`, `varwidth`, `staplewidth`, options for outliers, medians and whiskers, a `colour` aesthetic, and boxes at the values of a continuous `x` or for each `group` (#231)
- Layers that consist of several parts, such as `geom_crossbar`, are drawn in the order that they are added, instead of last
- `geom_contour` and `geom_contour_filled` draw the contours of `z`. The density of points is only drawn by `geom_density_2d` and `geom_density_2d_filled` (#221)
- `geom_density_2d` has contours that do not continue at the opposite edge, and `bins`, `binwidth`, `contour_var`, `adjust`, `h`, `n`, `after_stat(level)` and `contour = false` (#222)
- `geom_smooth` has a band by default, more methods ("gam", "glm" and functions), `formula`, `method_args`, `fullrange`, `n` and `xseq`, fits on the scale of the axes, and refuses unknown methods. `geom_quantile` has `method = "rqss"` (#233)
- `geom_text` and `geom_label` have `hjust`, `vjust`, `angle`, `family`, `fontface`, `lineheight`, `check_overlap`, `parse` and `size_unit`, and a scale for `size`. Text is centered by default (#234)
- New: `stat_count`, `stat_bin`, `stat_density`, `stat_boxplot`, `stat_smooth` and other statistics, which can be drawn with any `geom`. All geoms can use a `stat`, and `geom_boxplot(stat = "identity")` draws boxes that are already calculated (#224)
- New: `stat_summary`, `stat_summary_bin`, `stat_summary_2d` and `stat_summary_hex`, and the functions `mean_se`, `mean_cl_normal`, `mean_cl_boot`, `mean_sdl` and `median_hilow` (#225)
- New: `stat_ellipse` (#226)
- New: `stat_manual`, `stat_connect`, `stat_align` and `stat_unique` (#227)
- New: `geom_function` and `stat_function` (#216)
- New: `geom_raster` (#220)
- New: `geom_curve` and `geom_spoke`, and an `arrow()` for `geom_segment`, `geom_path`, `geom_line` and `geom_step`. `lineend` and `linejoin` can be used for lines (#218)
- New: `annotate`, `annotation_custom` for insets, `annotation_raster`, `annotation_logticks`, `annotation_map` and `annotation_borders`. `-Inf` and `Inf` are the edges of the plot in all geoms (#215)
- New: `geom_dotplot` (#217)
- New: `geom_map`, `map_data`, `coord_quickmap`, and `coord_map` with 17 projections or your own function (#219)
- New: shapes by number (0 to 25) or character, line types by number or as strings such as "1343", `distribution` and `dparams` in `geom_qq` and `geom_qq_line`, and `outside` in `geom_rug` (#239)
- `facet_wrap` and `facet_grid` accept several variables, functions of columns with `vars` or `@vars`, and formulas. The rows and columns of `facet_grid` can be given without names. Combinations and levels that are not in the data have no panel in `facet_wrap`, and unknown arguments are errors (#253)
- New: the `labeller` argument of facets, with `label_value`, `label_both`, `label_context`, `label_wrap_gen`, `as_labeller` and `labeller` (#254)
- Facets have one title for each axis, and axes only at the edges when scales are fixed. New arguments: `space`, `axes`, `axis_labels`, `as_table`, `drop`, `margins` (`facet_grid`), `dir` and `strip_position` (`facet_wrap`). `facet_wrap` chooses a grid that is close to a square, free scales in `facet_grid` are shared by a row or column, free axes only show their own categories, and `switch = "x"` and `"y"` are no longer confused. New: `facet_null` (#255)
- New: `coord_transform`, and the arguments `expand`, `reverse` and `ratio` of coords. `geom_boxplot`, `geom_bin_2d`, `geom_hex` and `geom_quantile` calculate their statistics on the scale of the axis, like other geoms. Boxplots work with `coord_polar` (#256)
- New: `coord_radial` (parts of circles, with a hole, limits, and text that follows the angle), `guide_axis_theta`, and `start` and `direction` in `coord_polar`. Limits and transformed scales work with polar coordinates (#257)
- New: `theme` has the names of ggplot2, such as `axis_text_x` and `panel_grid_major`, with `element_text`, `element_line`, `element_rect`, `element_blank`, `element_geom`, `rel` and `margin`. Also new are `theme_gray`, `theme_bw`, `theme_linedraw`, `theme_classic`, `theme_void` and `theme_test`, the functions `get_theme`, `set_theme`, `update_theme` and `replace_theme`, and `theme_sub_axis` and similar ones. `theme` can be used together with Makie. Labels of facets have a grey background without a border (#258)
- New: `ggsave` has `units`, `dpi`, `device`, `bg` and `create_dir`, returns the path, and saves `last_plot()` if it gets no plot (#259)
- New: `coord_sf` with `crs`, `default_crs`, limits and lines of longitude and latitude (changing between reference systems needs Proj.jl), `geom_sf_text`, `geom_sf_label` and `stat_sf_coordinates` (#223)
- Calculated aesthetics work in `geom_bar`, and positions such as `ymin` can be constants, as in `geom_rect(ymin = 0, ymax = 5)`
- `geom_col` and `geom_bar` stack bars if there is a `group` aesthetic, and `geom_errorbar`, `geom_smooth`, `geom_violin` and others accept positional aesthetics
- `outlier_shape = nothing` hides the outliers of boxplots, and points with a `fill` and a `color` always have an outline
- `geom_col` is horizontal if `y` has categories, missing values can be stacked and dodged, and the lines of `geom_hline`, `geom_vline` and `geom_abline` can have their own data in a plot with `x` and `y`

## v1.1.0

New geoms

- `geom_abline`, `geom_rug`, `geom_crossbar`, `geom_count`, `geom_qq`, `geom_qq_line`, `geom_freqpoly`, `geom_bin_2d` (`geom_bin2d`) and `stat_ecdf`
- `geom_quasirandom` and `position_quasirandom` spread points by their density (#202)
- `geom_tile` accepts `fill` (any type of data, with fill scales, outlines, `width` and `height`)
- `geom_label` draws a box around the text; `geom_text` and `geom_label` accept `label` and `size`
- `geom_smooth` has `se`, `level` and `span`, and a confidence band for loess
- `geom_histogram` has `binwidth`, `center`, `boundary`, `closed` and `position`, and bins are the same for all groups and facets
- `geom_jitter` has `width` and `height` in data units, `geom_errorbar` has `width` in data units, and `geom_step` has `direction`

Positions, coordinates, and scales

- `position_dodge`, `position_jitter`, `position_nudge`, `position_stack`, `position_fill` and `position_identity`
- `coord_flip`, `coord_polar`, `coord_fixed` (`coord_equal`) and `coord_cartesian`
- `scale_color_*` and `scale_fill_*`: `gradient`, `gradient2`, `gradientn`, `brewer`, `distiller`, `viridis_c` and `viridis_d`
- `scale_linetype` (`scale_linetype_manual`); `shape` and `linetype` can be mapped without adding a scale
- `scale_x_continuous` and `scale_y_continuous` have `breaks`, `n_breaks`, `limits`, `expand` and `position`
- `labs(caption = ...)` and `theme(legend_position = ...)` ("top", "bottom", "left", "right" or "none")

Aesthetics

- Positional aesthetics can be calculated, as in `@aes(x / 10, y)` (#140)
- `after_stat` maps an aesthetic to a value that is calculated by the geom, as in `@aes(y = after_stat(density))` (#194)
- `stat = "count"` counts rows in geoms such as `geom_text`, to label the bars of `geom_bar` (#110)

Bug fixes

- `scale_fill_*` and constant colors such as `fill = "#336699"` work in all geoms, and `scale_fill_binned` exists
- Legends are named after the column, combine color, shape and line type, are not changed by layers with a fixed color, and can be shown together with a colorbar
- `geom_bar` works in facets and when `fill` is the same variable as `x`; `geom_col` stacks repeated values of `x`
- `facet_grid` works with only `rows` or only `cols`; facets can be numbers; layers without the facet variable are repeated in every facet
- `geom_hline` and `geom_vline` work when the plot has other aesthetics; `geom_rect` is drawn; violins are placed side by side
- `coord_*` and scales accept limits with one open end, such as `ylim = (3000, nothing)`
- Axes of `Date` and `DateTime` columns show dates (#211), and any number of layers, groups and statistics can use them (#179). Widths are in days
- `geom_tile` with `z` has a colorbar, and follows continuous fill scales. Facets share the same colors (#210)
- Options accept every type that Makie does, such as a vector of `breaks` in `geom_density_2d`, or a ColorScheme as `colormap` (#186)
- RDatasets, which was not used, is no longer a dependency. It kept CSV.jl at an old version that does not load on Julia 1.13
- Adding to a plot no longer changes the original plot, or removes its facets or theme

Changes to how existing plots look

- Continuous colors use the whole palette between the smallest and largest value, which matches the colorbar. They used to be scaled from zero
- The first group is at the top of stacked bars, as in ggplot2
- Facets are sorted, instead of in the order of the data
- Grouped histograms and areas are stacked instead of drawn over each other. Use `position = "identity"` for the old behavior

## v0.8.0 - 2024-09-18
- Breaking refactor, at least internally. Changes definitions of structs, replaces calculation backend
- Calculations now work in macro aes
- Fixes numerous small issues
- Plots and geoms can now be broadcast

## v0.7.3 - 2024-04-18

- `geom_boxplot` now correctly handles color as a grouping aesthetic
- automatic legend creation for color aes

## v0.7.2 - 2024-04-16

- Bug Fix: re-enables support for adding default aes outside of `ggplot()` (e.g. `ggplot() + aes(x=:x, y=:y)`)
- Bug Fix: geom args were not passing to makie by default

## v0.7.1 - 2024-04-14

- Re-enables scale_colour_*
- Bug fix in `geom_vline` and unit tests for `geom_vline` and `geom_hline` (thanks @adknudson) 

## v0.7.0 - 2024-04-12

- Fixes color scales (manual, binned, discrete, and continuous). 

## v0.6.5 - 2024-04-09

- Allow use of Julia 1.9 (1.10 is still the recommended version)

## v0.6.4 - 2024-04-08

- Bug Fix: Implementations of subtract and divide in 0.6.3 were not correct
- Functions wrapped with `aesthetics_function` can now be applied to multiple columns in aes

## v0.6.3 - 2024-04-07

- Support for `+`, `-`, `*`, and `/` inside `aes` function to specify calculated aesthetics
- Experimental support for functions applied to symbols in `aes` to allow arbitrarily complex calculated aesthetics (use `>>` operator to "pipe" the aes symbol to the function, or use `aesthetics_function(your_function::Function)` to create a version of the function that will work inside `aes` "normally", e.g. `aes(your_function(:x))`)

## v0.6.2 - 2024-04-03

- Custom labelling functions or formatting strings from Format.jl can now be passed to scales

## v0.6.1 - 2024-04-02

- Tests have been added for all currently supported geom_* functions
- Bug Fix: Repairs geoms that were broken by removal of AlgebraOfGraphics
- Basic functionality from {patchwork} (`+`, `|`, and `/` operators for plot composition) is now supported
- Column transformation functions have been standardized to allow easier declaration of new geom functions
- Support added for "compound geoms" that use more than one underlying Makie.jl plot (e.g. `geom_smooth`)
- Adds support for `stat_*` functions that modify the underlying data prior to plotting
- Adds functionality to automatically convert arguments to Types expected by Makie.jl

## v0.6.0 - 2024-02-27

- Dependency on AlgebraOfGraphics.jl removed
- Support for positional aes specification (e.g. @aes(x, y) instead of @aes(x = x, y = y))
- Support for horizontal bars in geom_bar and geom_col
- All Makie plotting arguments are supported via passthrough (as either aes or args)
- Breaks: geom_smooth, geom_contour, facet_wrap, facet_grid, all tests

## v0.5.5 - 2024-02-20

- Bug fix: Documentation now deploys correctly
- Documentation has been expanded to include an initial "How To" section
- Bug fix: geom_hline() and geom_vline() now work as expected
- Bug fix: linewidth option for geom_line() now works

## v0.5.4 - 2024-01-25

- Bug fix: geom_density now works in Julia v1.10
- Bug fix: plots now display inside of Pluto.jl

## v0.5.3 - 2023-11-28

- Bug fix: `labs()` and themes work with piping interface
- Added Chain as dependency and re-export `@chain` - this will make it easier to use the piping interface.

## v0.5.2

- Function-based interface has completely replaced the macro-based interface. 
