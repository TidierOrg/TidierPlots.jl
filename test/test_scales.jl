# issue 177 - scales that change points and lines, and their legends

@testsnippet LegendSetup begin
    # titles, labels and elements of the only legend of a plot
    function legend_of(p)
        title, entries = only(TidierPlots.as_GridLayout(p).content[2][2].content[1][2].kwargs[:entrygroups])
        return (title=title, labels=[e.label[] for e in entries], elements=[only(e.elements) for e in entries])
    end
    attribute(l, name) = [Makie.to_value(e.attributes[name]) for e in l.elements]
    points = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
    lines_df = DataFrame(x=repeat(1:3, 3), y=1:9, w=repeat([1.0, 2, 3], inner=3))
end

@testitem "custom shape scale" setup=[TidierPlotsSetup, LegendSetup] begin
    p = points + geom_point(@aes(shape = species)) +
        scale_shape(values=["square", "diamond", "triangle"], name="Kind")
    l = legend_of(p)
    @test l.title == "Kind"
    @test l.labels == ["Adelie", "Chinstrap", "Gentoo"]
    @test attribute(l, :marker) == [:rect, :diamond, :utriangle]
    @test !plot_images_equal(p + guides(shape="none"), points + geom_point())

    # more categories than shapes
    @test_throws ArgumentError draw_ggplot(points + geom_point(@aes(shape = species)) + scale_shape(values=["square"]))
    many = DataFrame(x=1:7, y=1:7, s=string.('a':'g'))
    @test_throws "Too many unique values" draw_ggplot(ggplot(many, aes(x=:x, y=:y, shape=:s)) + geom_point())
end

@testitem "linewidth scale with legend" setup=[TidierPlotsSetup, LegendSetup] begin
    p = ggplot(lines_df, aes(x=:x, y=:y, group=:w, linewidth=:w)) + geom_line() +
        scale_linewidth(name="Width", range=[1, 9], guide="legend")
    l = legend_of(p)
    @test l.title == "Width"
    @test l.labels == ["1", "2", "3"]
    @test attribute(l, :linewidth) == [1, 5, 9]
    @test plot_will_render(p)
    drawn = TidierPlots.as_GridLayout(p).content[1][2].content[1][2].plots
    @test [q.kwargs[:linewidth] for q in drawn] == [1, 5, 9]
end

@testitem "alpha scale with legend" setup=[TidierPlotsSetup, LegendSetup] begin
    df = DataFrame(x=1:5, y=1:5, a=0:4)
    p = ggplot(df, aes(x=:x, y=:y, alpha=:a)) + geom_point(size=20) +
        scale_alpha(name="Value", range=[0.2, 1], guide="legend")
    l = legend_of(p)
    @test l.title == "Value"
    @test l.labels == ["0", "1", "2", "3", "4"]
    @test attribute(l, :alpha) ≈ [0.2, 0.4, 0.6, 0.8, 1]
    @test plot_will_render(p)
    drawn = only(TidierPlots.as_GridLayout(p).content[1][2].content[1][2].plots)
    @test alpha.(drawn.kwargs[:color]) ≈ [0.2, 0.4, 0.6, 0.8, 1]
end

@testitem "custom scale" setup=[TidierPlotsSetup] begin
    # sizes in the units of Makie, without a range
    double(x) = 2 .* x
    df = DataFrame(x=1:3, y=1:3, s=[5, 10, 20])
    p = ggplot(df, aes(x=:x, y=:y, size=:s)) + geom_point()
    expected = Makie.plot(Makie.SpecApi.GridLayout(Makie.SpecApi.Axis(
        plots=[Makie.PlotSpec(:Scatter, 1:3, 1:3; markersize=[10, 20, 40], color=:black)], xlabel="x", ylabel="y")))
    custom = p + scale_custom(:markersize, double) + guides(markersize="none")
    @test plot_images_equal(custom, expected)
    @test plot_images_equal(scale_custom(p, :markersize, double) + guides(markersize="none"), expected)

    colors(x) = [v > 5 ? RGB(1, 0, 0) : RGB(0, 0, 1) for v in x]
    c = ggplot(df, aes(x=:x, y=:y, color=:s)) + geom_point() +
        scale_custom(:color, colors, Dict(:color => Dict{Symbol,Any}(:guide => :none)))
    drawn = only(TidierPlots.as_GridLayout(c).content[1][2].plots)
    @test RGB.(drawn.kwargs[:color]) == colors(df.s)
end

# issue 250
@testitem "size, linewidth, alpha and shape scales" setup=[TidierPlotsSetup, LegendSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    df = DataFrame(x=1:5, y=1:5, z=[0, 25, 50, 75, 100], w=[3.1, 14.5, 16.89, 20, 41], g=string.('a':'e'))
    p = ggplot(df, @aes(x, y))
    sizes(q) = only(drawn(q)).kwargs[:markersize]

    # areas and widths
    by_size = p + geom_point(@aes(size = z))
    @test sizes(by_size) ≈ [5, 12.5, 5 + 15 * sqrt(0.5), 5 + 15 * sqrt(0.75), 20]
    @test sizes(by_size + scale_size(range=(0, 10))) == sizes(by_size + scale_size_area(max_size=10)) ≈ 10 .* sqrt.(df.z ./ 100)
    @test sizes(by_size + scale_radius(range=(0, 10))) == [0, 2.5, 5, 7.5, 10]
    @test sizes(p + geom_point(@aes(size = w)) + scale_size_area(max_size=10)) ≈ 10 .* sqrt.(df.w ./ 41)
    @test sizes(by_size + scale_size_binned(range=(0, 10), breaks=[30, 60], area=false)) == [0, 0, 5, 10, 10]
    @test sizes(p + geom_point(@aes(size = g)) + scale_size_discrete(range=(1, 5))) == 1:5
    @test_throws "can't be used for categories" draw_ggplot(p + geom_point(@aes(size = g)) + scale_size())

    # legends with round numbers
    @test legend_of(p + geom_point(@aes(size = w))).labels == ["10", "20", "30", "40"]
    @test legend_of(by_size + scale_size(breaks=[0, 100], labels=["low", "high"])).labels == ["low", "high"]
    @test legend_of(by_size + scale_size_binned(breaks=[30, 60])).labels == ["0 – 30", "30 – 60", "60 – 100"]

    # alpha and linewidth do not need a scale
    see_through = p + geom_point(@aes(alpha = z))
    @test alpha.(only(drawn(see_through)).kwargs[:color]) ≈ [0.1, 0.325, 0.55, 0.775, 1]
    @test legend_of(see_through).title == "z"
    @test length(legend_of(p + geom_point(@aes(alpha = g))).labels) == 5
    @test plot_will_render(see_through + scale_alpha_binned())
    wide = p + geom_segment(@aes(xend = x + 1, yend = y, linewidth = z))
    @test extrema(reduce(vcat, [l.kwargs[:linewidth] for l in drawn(wide)])) == (1, 5)
    @test legend_of(wide).labels == ["0", "25", "50", "75", "100"]
    @test plot_will_render(wide + scale_linewidth_binned())

    # shapes
    shapes = p + geom_point(@aes(shape = g))
    @test only(drawn(shapes + scale_shape(solid=false))).kwargs[:marker][1] == TidierPlots._shape_numbers[1]
    binned = p + geom_point(@aes(shape = z)) + scale_shape_binned(breaks=[30, 60])
    @test only(drawn(binned)).kwargs[:marker] == [:circle, :circle, :cross, :utriangle, :utriangle]
    @test plot_will_render(binned)
end
