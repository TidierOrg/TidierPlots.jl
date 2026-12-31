# names that are described together with another one, so that `?name` works for all of them

const _described_with = Dict{Symbol,Any}(
    :aes => [Symbol("@aes"), Symbol("@es")],
    :autoplot => [:autolayer],
    :coord_fixed => [:coord_equal],
    :cut_interval => [:cut_number, :cut_width],
    :draw_key_point => [Symbol(:draw_key_, k) for k in (:abline, :blank, :boxplot, :label, :line, :linerange, :path, :pointrange,
        :polygon, :rect, :smooth, :text, :timeseries, :vline)],
    :element_text => [:element_blank, :element_geom, :element_line, :element_rect],
    :geom_bin_2d => [:geom_bin2d],
    :geom_contour => [:geom_contour_filled],
    :geom_density_2d => [:geom_density_2d_filled, :geom_density2d, :geom_density2d_filled],
    :geom_function => [:stat_function],
    :geom_qq => [:geom_qq_line],
    :get_theme => [:set_theme, :update_theme, :replace_theme, :theme_get, :theme_set, :theme_update, :theme_replace],
    :guide_axis => [:guide_axis_logticks],
    :guide_colorbar => [:guide_colourbar, :guide_colorsteps, :guide_coloursteps],
    :guide_legend => [:guide_bins],
    :is_ggplot => [:is_layer, :is_mapping, :is_theme, :is_facet, :is_coord],
    :label_value => [:label_both, :label_context],
    :labs => [:xlab, :ylab, :ggtitle],
    :last_plot => [:get_last_plot, :set_last_plot],
    :layer_data => [:get_layer_data],
    :lims => [:xlim, :ylim],
    :margin => [:margin_auto],
    :position_dodge => [:position_dodge2],
    :position_stack => [:position_fill],
    :scale_alpha => [Symbol(:scale_alpha_, k) for k in (:binned, :continuous, :discrete)],
    :scale_color_identity => [Symbol(:scale_, k, :_identity) for k in (:colour, :fill, :alpha, :size, :shape, :linetype, :linewidth)],
    :scale_color_manual => [Symbol(:scale_, k, :_manual) for k in (:colour, :fill, :alpha, :size, :shape, :linetype, :linewidth)],
    :scale_linewidth => [Symbol(:scale_linewidth_, k) for k in (:binned, :continuous, :discrete)],
    :scale_shape => [:scale_shape_binned, :scale_shape_discrete],
    :scale_size => [:scale_radius; [Symbol(:scale_size_, k) for k in (:area, :binned, :continuous, :discrete)]],
    :scale_x_binned => [:scale_y_binned],
    :scale_x_continuous => [:scale_y_continuous; [Symbol(:scale_, a, :_, k) for a in (:x, :y)
                                                  for k in (:log, :log2, :log10, :logit, :pseudolog10, :symlog10, :reverse, :sqrt)]],
    :scale_x_date => [:scale_y_date; [Symbol(:scale_, a, :_, k) for a in (:x, :y) for k in (:datetime, :time)]],
    :scale_x_discrete => [:scale_y_discrete],
    :stat_bin_2d => [:stat_bin2d],
    :stat_bin_hex => [:stat_binhex],
    :stat_density_2d => [:stat_density2d],
    :stat_density_2d_filled => [:stat_density2d_filled],
    :stat_sf_coordinates => [:geom_sf_text, :geom_sf_label],
    :stat_summary_2d => [:stat_summary2d],
    :theme_gray => [:theme_grey, :theme_bw, :theme_linedraw, :theme_classic, :theme_void, :theme_test],
    :theme_sub_axis => [[Symbol(:theme_sub_axis_, k) for k in (:x, :y, :top, :bottom, :left, :right)];
        [Symbol(:theme_sub_, k) for k in (:legend, :panel, :plot, :strip)]],
    :vars => [Symbol("@vars")])

# the same scales have three names, and one page describes several of them
for (first_, others) in ((:continuous, (:binned,)), (:discrete, ()), (:date, (:datetime,)),
    (:gradient, (:gradient2, :gradientn, :steps, :steps2, :stepsn)), (:brewer, (:distiller, :fermenter)),
    (:hue, (:grey, :gray)), (:viridis_c, (:viridis_d, :viridis_b)))
    names_ = [Symbol(:scale_, a, :_, k) for k in (first_, others...) for a in (:color, :colour, :fill)]
    first_ == :date && append!(names_, [Symbol(:scale_, a, :_, k) for a in (:alpha, :size) for k in (:date, :datetime)])
    _described_with[Symbol(:scale_color_, first_)] = names_[2:end]
end

let docs = Base.Docs.meta(@__MODULE__), binding(name) = Base.Docs.Binding(@__MODULE__, name)
    for (name, others) in _described_with, other in others
        docs[binding(other)] = docs[binding(name)]
    end
end

@testitem "everything is documented" setup=[TidierPlotsSetup] begin
    docs = Base.Docs.meta(TidierPlots)
    own = filter(n -> Base.binding_module(TidierPlots, n) == TidierPlots, names(TidierPlots))
    # recipes for Makie have their own
    without = filter(n -> !haskey(docs, Base.Docs.Binding(TidierPlots, n)), own)
    @test setdiff(without, [:TidierPlots]) == []
    @test all(others -> all(in(names(TidierPlots)), others), values(TidierPlots._described_with))
    @test occursin("scale_x_log10", string(Base.Docs.doc(Base.Docs.Binding(TidierPlots, :scale_y_log10))))
end
