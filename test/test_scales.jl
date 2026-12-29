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
