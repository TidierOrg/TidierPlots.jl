# geoms that use the `weight` aesthetic
const _weight_geoms = ("geom_bar", "geom_histogram", "geom_freqpoly", "geom_density", "geom_smooth", "geom_smooth_band", "geom_quantile",
    "geom_boxplot", "geom_violin", "geom_violin_quantiles", "stat_ecdf", "geom_bin_2d", "geom_hex", "geom_count")

# layers that belong to another one, which has all of the aesthetics
const _secondary_geoms = ("geom_smooth_band", "geom_crossbar_middle", "geom_violin_quantiles")

"""
Internal function. Warns about aesthetics of a layer that it does not use. Aesthetics of the whole plot can be for other layers.
"""
function warn_unused_aes(geom, geom_name, makie_names, visual, required_aes, args_dict)
    geom_name in _secondary_geoms && return
    get(args_dict, "stat", get(geom.args, "stat", nothing)) == "count" && return
    known = union(accepted_options_by_type(visual), Symbol.(required_aes), Symbol.(geom.required_aes), geom.grouping_aes,
        _internal_geom_options, [:fill, :color, :colour, :points, :alpha])
    geom_name in ("geom_text", "geom_label") && union!(known, _text_aes)
    unused = [k for k in keys(geom.aes) if k == :weight ? !(geom_name in _weight_geoms) : !(k in known || get(makie_names, k, k) in known)]
    isempty(unused) || @warn "$geom_name does not use the aesthetic$(length(unused) == 1 ? "" : "s") $(join(sort(unused), ", "))."
    return
end

# issue 230
@testitem "weights" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    # weights are the same as repeated rows
    df = DataFrame(x=[1.0, 2, 3, 5, 6, 8], y=[2.0, 1, 4, 3, 6, 5], g=["a", "a", "b", "b", "a", "b"], w=[1, 3, 2, 1, 4, 2])
    long = df[reduce(vcat, [fill(i, w) for (i, w) in enumerate(df.w)]), :]
    values(p) = [a for s in drawn(p) for a in s.args]
    same(p, q) = all(a == b || a ≈ b for (a, b) in zip(values(p), values(q))) && length(values(p)) == length(values(q))
    for geom in (geom_histogram, geom_freqpoly, stat_ecdf, () -> geom_density(bw=1))
        @test same(ggplot(df, @aes(x, weight = w)) + geom(), ggplot(long, @aes(x)) + geom())
        @test !same(ggplot(df, @aes(x)) + geom(), ggplot(long, @aes(x)) + geom())
    end
    for geom in (() -> geom_smooth(method="lm", se=false), geom_quantile)
        @test same(ggplot(df, @aes(x, y, weight = w)) + geom(), ggplot(long, @aes(x, y)) + geom())
    end
    colors(p) = [s.kwargs[:color] for s in drawn(p)]
    for geom in (() -> geom_bin_2d(bins=2), () -> geom_hex(bins=2))
        @test colors(ggplot(df, @aes(x, y, weight = w)) + geom()) == colors(ggplot(long, @aes(x, y)) + geom())
    end
    counts(p) = [s.kwargs[:markersize] for s in drawn(p)]
    @test counts(ggplot(df, @aes(x, y, weight = w)) + geom_count()) == counts(ggplot(long, @aes(x, y)) + geom_count())

    # all weights are the same as none, for loess, too
    x, y = collect(1.0:20), sin.(1:20) .+ (1:20)
    @test TidierPlots.loess_fit(x, y, ones(20), [5.0, 10], 0.75, 0.95)[2] ≈ TidierPlots.loess_interval(x, y, [5.0, 10], TidierPlots.loess_fit(x, y, ones(20), [5.0, 10], 0.75, 0.95)[1], 0.75, 0.95)[1]

    p = ggplot(penguins, @aes(species, bill_length_mm, weight = body_mass_g))
    for g in (geom_boxplot(), geom_violin(draw_quantiles=0.5))
        @test plot_will_render(p + g)
    end
    @test drawn(p + geom_boxplot())[1].kwargs[:weights] isa AbstractVector
    @test plot_will_render(ggplot(penguins, @aes(bill_length_mm, bill_depth_mm, weight = body_mass_g)) + geom_smooth(se=true))

    # aesthetics that are not used
    q = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm))
    @test_logs (:warn, r"geom_point does not use the aesthetic weight") drawn(q + geom_point(@aes(weight = body_mass_g)))
    @test_logs (:warn, r"geom_point does not use the aesthetics nope, other") drawn(q + geom_point(@aes(nope = species, other = sex)))
    @test_logs drawn(q + geom_point(@aes(color = species, size = body_mass_g, group = sex, shape = island)))
end
