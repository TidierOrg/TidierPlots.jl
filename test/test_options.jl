# options of geoms that are not used in the examples of the documentation

@testsnippet LayoutSetup begin
    first_axis(x) = x isa Makie.BlockSpec ? x : first_axis(x.content[1][2])
    axis_of(p) = first_axis(TidierPlots.as_GridLayout(p))
    drawn(p) = axis_of(p).plots
    df = DataFrame(x=["a", "a", "b"], y=[1.0, 2, 4], g=["u", "v", "u"], n=[1, 2, 3])
    base = ggplot(df, aes(x=:x, y=:y))
end

@testitem "bar and box plot options" setup=[TidierPlotsSetup, LayoutSetup] begin
    # repeated rows are stacked, unless the position is identity
    @test only(drawn(base + geom_col())).kwargs[:stack] == [2, 1, 2]
    @test !haskey(only(drawn(base + geom_col(aes(fill=:g), position="identity") )).kwargs, :stack)
    @test only(drawn(base + geom_col(width=0.5))).kwargs[:gap] == 0
    @test all(q -> q.kwargs[:gap] == 0, drawn(base + geom_boxplot(width=0.5)))

    # a box plot of a single variable
    @test plot_will_render(ggplot(penguins, @aes(y = body_mass_g)) + geom_boxplot())
    # every line of a box has the color of the outline
    box = first(drawn(ggplot(penguins, @aes(x = species, y = body_mass_g)) + geom_boxplot(color="red")))
    @test all(k -> RGB(Makie.to_color(box.kwargs[k])) == RGB(1, 0, 0), (:whiskercolor, :mediancolor, :outliercolor))
end

@testitem "step directions" setup=[TidierPlotsSetup, LayoutSetup] begin
    steps = ggplot(DataFrame(x=1:3, y=[1, 3, 2]), aes(x=:x, y=:y))
    for (direction, step) in ("hv" => :post, "vh" => :pre, "mid" => :center)
        @test only(drawn(steps + geom_step(direction=direction))).kwargs[:step] == step
        @test plot_will_render(steps + geom_step(direction=direction) + coord_flip())
    end
    @test_throws ArgumentError draw_ggplot(steps + geom_step(direction="up"))
    @test TidierPlots._stair_corners([1, 2], [1, 3], :center) == ([1, 1.5, 1.5, 2], [1, 1, 3, 3])
end

@testitem "histogram bins and direction" setup=[TidierPlotsSetup, LayoutSetup] begin
    @test TidierPlots.bin_edges((0, 4); bins=5, center=0) ≈ -0.5:4.5
    p = ggplot(penguins, @aes(x = bill_length_mm))
    up, across = only(drawn(p + geom_histogram())), only(drawn(p + geom_histogram(direction=:x)))
    @test across.kwargs[:direction] == :x
    @test across.args == up.args
    @test plot_will_render(p + geom_histogram(direction=:x))
end

@testitem "bands, polygons and dodged bars in other coordinates" setup=[TidierPlotsSetup, LayoutSetup] begin
    band = ggplot(DataFrame(x=1:3, lo=[1, 2, 1], hi=[2, 4, 3]), aes(x=:x, ymin=:lo, ymax=:hi)) + geom_ribbon()
    @test only(drawn(band + coord_flip())).kwargs[:direction] == :y
    @test plot_will_render(band + coord_flip())
    @test plot_will_render(band + coord_polar())

    triangle = ggplot(DataFrame(x=[0, 1, 0.5], y=[0, 0, 1]), aes(x=:x, y=:y)) + geom_polygon()
    shape = only(TidierPlots.polar_shapes(TidierPlots.LayerSpec(:Poly, Any[Point2f[(0, 0), (1, 0), (0.5, 1)]], Dict{Symbol,Any}())))
    # the edges can curve, and go through the corners
    @test length(shape[2]) == 120
    @test shape[2][[1, 41, 81]] ≈ [0, 1, 0.5]
    @test shape[3][[1, 41, 81]] ≈ [0, 0, 1]
    @test plot_will_render(triangle + coord_polar())

    # two bars side by side share the width of one
    bars = TidierPlots.LayerSpec(:BarPlot, Any[[1, 1], [2, 3]], Dict{Symbol,Any}(:dodge => [1, 2], :width => 1, :gap => 0))
    @test TidierPlots.bar_rectangles(bars) == [(0.5, 1.0, 0, 2), (1.0, 1.5, 0, 3)]
    @test plot_will_render(ggplot(penguins, @aes(x = species, fill = sex)) + geom_bar(position="dodge") + coord_polar())
end

@testitem "columns of shapes made of points" setup=[TidierPlotsSetup, LayoutSetup] begin
    # other aesthetics are repeated for every corner
    r = DataFrame(a=[1, 3], b=[2, 4], lo=[0, 0], hi=[1, 2], g=["u", "v"])
    rects = drawn(ggplot(r, aes(xmin=:a, xmax=:b, ymin=:lo, ymax=:hi, fill=:g)) + geom_rect())
    @test length(rects) == 2
    @test rects[1].kwargs[:color] != rects[2].kwargs[:color]
    t = DataFrame(x=[0, 1, 0, 2, 3, 2], y=[0, 0, 1, 0, 0, 1], g=repeat(["u", "v"], inner=3))
    @test length(drawn(ggplot(t, aes(x=:x, y=:y, fill=:g)) + geom_polygon())) == 2
    s = DataFrame(a=[1, 2], b=[2, 3], y=[1, 2], z=[2, 1], g=["u", "v"])
    @test length(drawn(ggplot(s, aes(x=:a, xend=:b, y=:y, yend=:z, color=:g)) + geom_segment())) == 2
end

@testitem "captions, symbols and shared colorbars" setup=[TidierPlotsSetup, LayoutSetup] begin
    p = ggplot(DataFrame(x=1:3, y=1:3, a=[1, 2, 3], b=[2, 5, 4]), aes(x=:x, y=:y))
    page = TidierPlots.as_GridLayout(p + geom_point() + labs(caption="Source")).content
    @test last(page)[2].type == :Label
    @test last(page)[2].kwargs[:text] == "Source"

    # a colorbar covers all layers with the same title
    both = p + geom_point(aes(color=:a)) + geom_point(aes(color=:b)) + labs(color="value")
    @test TidierPlots.as_GridLayout(both).content[2][2].content[1][2].kwargs[:limits] == (1, 5)

    # names can be symbols as well as text
    @test TidierPlots.resolve_position!(Dict{Any,Any}("position" => :dodge))["position"] == "dodge"
    @test scale_shape(values=[:rect, :circle]).palette[:marker](["a", "b"]) == [:rect, :circle]
    # colors can be mapped by their name in Makie
    outline = p + geom_point(aes(strokecolor=:a), strokewidth=2)
    @test TidierPlots.color_scale_keys(:strokecolor, Dict(:strokecolor => :a => identity), Dict(), "geom_point") == [:strokecolor]
    @test plot_will_render(outline)
end
