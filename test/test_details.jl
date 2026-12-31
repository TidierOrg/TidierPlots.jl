# parts of the package that need unusual plots

@testitem "layers on axes that are not straight" setup=[TidierPlotsSetup] begin
    const F = TidierPlots
    simple(v, args, kwargs=Dict{Symbol,Any}()) = F.simplify_layer(F.LayerSpec(v, Any[args...], Dict{Symbol,Any}(kwargs)), ((0.0, 10.0), (0.0, 5.0)))
    outline(p) = extrema(first, p.exterior), extrema(last, p.exterior)

    lines = simple(:ScatterLines, ([1, 2], [3, 4]), Dict(:color => :red))
    @test [l.visual for l in lines] == [:Lines, :Scatter]
    @test all(l -> l.args == [[1, 2], [3, 4]] && l.kwargs[:color] == :red, lines)

    steps = only(simple(:Stairs, ([1, 2], [3, 4]), Dict(:step => :post)))
    @test steps.visual == :Lines
    @test Point2f.(steps.args...) == Point2f[(1, 3), (2, 3), (2, 4)]

    bars = only(simple(:Rangebars, ([1, 2], [0, 1], [3, 4])))
    @test isequal(bars.args, [[1, 1, NaN, 2, 2, NaN], [0, 3, NaN, 1, 4, NaN]])
    @test isequal(only(simple(:Rangebars, ([1, 2], [0, 1], [3, 4]), Dict(:direction => :x))).args, reverse(bars.args))

    # spans go from one end of the panel to the other
    @test outline(only(only(simple(:VSpan, (2, 3))).args[1])) == ((2, 3), (0, 5))
    @test outline(only(only(simple(:HSpan, ([2], [3]))).args[1])) == ((0, 10), (2, 3))

    # cells with edges, with centers, with two ends, and as columns
    z = [1 2 3; 4 5 6]
    for (x, y) in (([0, 1, 2], [0, 1, 2, 3]), ([0.5, 1.5], [0.5, 1.5, 2.5]), ((0, 2), (0, 3)))
        cells = only(simple(:Heatmap, (x, y, z)))
        @test length(cells.args[1]) == 6 && cells.kwargs[:color] == vec(z)
        @test outline(cells.args[1][2]) == ((1, 2), (0, 1)) # z[2, 1]
    end
    cells = only(simple(:Heatmap, ([1, 2, 1], [1, 1, 2], [7, 8, 9])))
    @test outline(cells.args[1][3]) == ((0.5, 1.5), (1.5, 2.5)) && cells.kwargs[:color] == [7, 8, 9]

    @test outline(F._as_polygon(Rect2f(1, 2, 3, 4))) == ((1, 4), (2, 6))
    @test_throws "Dotplot layers can't be drawn" simple(:DotStacks, ())

    # polygons with different outlines are plots of their own
    shapes = F.LayerSpec(:Poly, Any[[Rect2f(0, 0, 1, 1), Rect2f(2, 2, 1, 1)]], Dict{Symbol,Any}(:strokewidth => [1, 3], :color => [:red, :blue]))
    plots = F.bend_layer(shapes, identity, ((0.0, 3.0), (0.0, 3.0)))
    @test [(q.kwargs[:strokewidth], q.kwargs[:color]) for q in plots] == [(1, Makie.to_color(:red)), (3, Makie.to_color(:blue))]
end

@testitem "ranges and infinite ends of layers" setup=[TidierPlotsSetup] begin
    const F = TidierPlots
    arrows = F.LayerSpec(:Arrows2D, Any[[1, 2], [1, 1], [3, -4], [0, 1]], Dict{Symbol,Any}())
    @test extrema.(F.spec_ranges(arrows)) == ((-2, 4), (1, 2))

    shape = Makie.Polygon(Point2f[(-Inf, 0), (1, 0), (1, Inf)], [Point2f[(0, 0), (Inf, 1), (0, 1)]])
    moved = only(F.replace_infinite(F.LayerSpec(:Poly, Any[[shape]], Dict{Symbol,Any}()), ((-5, 5), (-2, 2))).args[1])
    @test moved.exterior == Point2f[(-5, 0), (1, 0), (1, 2)]
    @test moved.interiors == [Point2f[(0, 0), (5, 1), (0, 1)]]
    box = Rect2f(0, 0, 1, 1)
    @test F.replace_infinite(F.LayerSpec(:Poly, Any[[box]], Dict{Symbol,Any}()), ((-5, 5), (-2, 2))).args[1] == [box]
end

@testitem "stages, themes and values that depend on scales" setup=[TidierPlotsSetup] begin
    const F = TidierPlots
    @test after_scale("color") == after_scale(:color)
    @test first(stage(nothing; after_scale=:color)) == :color
    @test_throws "at least one value" stage(nothing)
    p = ggplot(penguins, @aes(x = species, y = bill_length_mm))
    fixed = layer_data(p + geom_point(aes(fill=stage(1; after_scale=:color)); color=:red))
    @test nrow(fixed) == nrow(penguins)
    # a color that is not given is black
    black = layer_data(p + geom_boxplot(aes(fill=after_scale(:color))))
    @test any(c -> all(==(Makie.to_color(:black)), Makie.to_color.(c)), [c for c in eachcol(black) if eltype(c) <: Colorant])
    @test_throws "not an aesthetic of this layer" F.as_GridLayout(p + geom_point(aes(color=after_scale(:linewidth))))
    @test from_theme(:ink)[2]() == :ink

    @test margin(1, 2, 3, 4) == margin(t=1, r=2, b=3, l=4) && margin_auto(5) == margin(5, 5, 5, 5)
    @test F._padding(3) == (3, 3, 3, 3) && F._padding((1, 2, 3, 4)) == (1, 2, 3, 4)
    @test F.nearest_side(:middle, (:left, :center, :right)) == :center
    @test (Makie.Attributes(fontsize=20) + theme(legend_position="top")) isa F.GGTheme
    @test repr((theme_bw() + theme_classic()).options.opt) == repr(theme_classic().options.opt)
    @test repr(theme_sub_axis(title=element_blank()).opt) == repr(theme(axis_title=element_blank()).opt)

    legend(p) = F.as_GridLayout(p).content[2][2].content[1][2].kwargs
    colored = p + geom_point(aes(color=:species))
    @test legend(colored + theme(legend_text=element_blank()))[:labelsize] == 0
    ticks = legend(ggplot(penguins, @aes(x = species, y = bill_length_mm, color = body_mass_g)) + geom_point() + theme(legend_ticks=element_line(colour="red", linewidth=3)))
    @test ticks[:tickcolor] in ("red", :red, Makie.to_color(:red)) && ticks[:tickwidth] == 3
    round_ = ggplot(penguins, @aes(x = bill_depth_mm, y = bill_length_mm)) + geom_point() + coord_polar()
    @test plot_will_render(round_ + theme(axis_text_theta=element_text(size=20), axis_title_x=element_blank()))
end

@testitem "map projections" setup=[TidierPlotsSetup] begin
    const F = TidierPlots
    project(name, args...) = F._projections[name][2](args...)
    @test all(project("rectangular", π / 3)(0.5, 1.0) .≈ (0.5, 0.5))
    @test all(project("cylequalarea", 0.0)(π / 6, 1.0) .≈ (1.0, 0.5))
    @test all(project("cylindrical")(π / 4, 1.0) .≈ (1.0, 1.0)) && isnan(project("cylindrical")(1.5, 0.0)[2])
    # the pole is the center, and the equator has a known radius
    for (name, radius) in ("stereographic" => 2, "azequalarea" => sqrt(2), "azequidistant" => π / 2)
        @test all(isapprox.(project(name)(π / 2, 0.3), (0, 0); atol=1e-9))
        @test hypot(project(name)(0.0, 0.3)...) ≈ radius
    end
    @test hypot(project("gnomonic")(π / 4, 1.0)...) ≈ 1 && isnan(project("gnomonic")(0.1, 1.0)[1])
    @test isnan(project("stereographic")(-1.4, 0.0)[1])

    @test_throws "no other arguments" coord_map((φ, λ) -> (λ, φ); lat0=30)
    area = DataFrame(x=[0, 20, 20, 0], y=[40, 40, 60, 60])
    p = ggplot(area, @aes(x = x, y = y)) + geom_polygon() + coord_map()
    @test plot_will_render(p + scale_x_continuous(breaks=[0, 10, 20]))

    # maps can be tables with geometries, collections of features, and geometries
    G = TidierPlots.GeoInterface
    square = Makie.Polygon(Point2f[(0, 0), (1, 0), (1, 1)])
    ring = G.Polygon([G.LinearRing([(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 0.0)])])
    features = G.FeatureCollection([G.Feature(ring; properties=(name="a",))])
    base = ggplot(DataFrame(x=[0, 1], y=[0, 1]), @aes(x = x, y = y)) + geom_point()
    for map_ in (DataFrame(geometry=[square]), features, square, [square, square])
        @test length(layer_data(base + annotation_map(map_), 1)[!, 1]) > 0
        @test plot_will_render(base + annotation_map(map_))
    end
    @test length(F.GeometryParts(G.Feature(ring; properties=(name="a",))).polygons) == 1
end

@testitem "messages about unusual values" setup=[TidierPlotsSetup] begin
    const F = TidierPlots
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
    @test_throws "linejoin should be" F.as_GridLayout(p + geom_path(linejoin="square"))
    @test_throws "switch should be" facet_grid(rows=:species, switch="z")
    @test_throws "Facets should be columns" facet_wrap(3)
    few = DataFrame(x=[1, 2, 3], y=[1, 2, 1])
    @test_logs (:warn, r"Too few points") match_mode = :any F.as_GridLayout(ggplot(few, @aes(x = x, y = y)) + stat_ellipse())
    line = DataFrame(x=1.0:6, y=1.0:6)
    @test_logs (:warn, r"not on a line") match_mode = :any F.as_GridLayout(ggplot(line, @aes(x = x, y = y)) + stat_ellipse(type="norm"))
    same = DataFrame(x=[1, 1, 2, 3, 4], y=[1, 1, 3, 2, 5], g=["a", "a", "b", "b", "b"])
    @test_logs (:warn, r"fewer than two different points") match_mode = :any F.as_GridLayout(ggplot(same, @aes(x = x, y = y, group = g)) + geom_density_2d())
end

@testitem "less common options" setup=[TidierPlotsSetup] begin
    const F = TidierPlots
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(F.as_GridLayout(p))
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))

    # facets
    @test length(F.facet_vars(:species => uppercase)) == 1
    @test F.same_axis(nothing, 1, (1, 1), (1, 2))

    # guides
    @test F.guide_kind(nothing) == :none && F.guide_kind(true) == :auto && F.guide_kind(false) == :none
    @test guide_colorsteps().kind == :colorsteps
    @test axis(p + geom_point() + guides(x=nothing)).kwargs[:xticklabelsvisible] == false
    @test axis(p + geom_point() + guides(y=guide_axis(angle=90))).kwargs[:yticklabelalign] == (:center, :bottom)

    # dates
    @test F.first_tick(DateTime(2020, 2, 3), Quarter(1)) == DateTime(2020, 4)
    @test F.to_date_ticks(Makie.WilkinsonTicks(4), true).n == 4
    @test F.to_date_ticks(([Date(2020)], ["a"]), true) == ([F.date_number(Date(2020))], ["a"])
    days = DataFrame(d=Date(2020):Month(1):Date(2020, 6), y=1:6)
    minor = axis(ggplot(days, @aes(x = d, y = y)) + geom_point() + scale_x_date(minor_breaks=[Date(2020, 2, 15)]))
    @test minor.kwargs[:xminorticks] == [F.date_number(Date(2020, 2, 15))]
    @test F.format_date(Date(2020, 3, 1), dateformat"mm") == "03"

    # scales
    @test F.scale_breaks(Dict{Symbol,Any}(:breaks => l -> [l[1], 2, 50]), (1, 3)) == [1, 2]
    @test scale_color_binned().palette[:color](3.0) isa Colorant
    @test F.is_color(RGB(1, 0, 0)) && F.is_color("red") && !F.is_color("Species")
    @test F.is_scale_value("size")(3) && !F.is_scale_value("size")("name")
    @test F.to_linestyle("dash") == :dash
    @test F.to_transformation(:log10) == F.to_transformation("log10")
    @test F._opaque(:red) == Makie.to_color(:red)
    @test plot_will_render(p + geom_point(@aes(size = body_mass_g)) + scale_size(guide="colorbar"))
    @test plot_will_render(p + geom_point(@aes(size = body_mass_g)) + scale_size(guide="colorsteps"))

    # statistics
    @test isequal(F.on_scale(DataFrame(x=[-1.0, 100]), :x, log10).x, [2.0])
    wide = F.violin_summary(DataFrame(y=[1.0, 2, 3]), Dict{Any,Any}(:trim => false))
    @test minimum(wide.y) < 1 && maximum(wide.y) > 3
    @test nrow(layer_data(p + stat_density_2d_filled())) > 0
    many = DataFrame(x=range(0, 10; length=1200))
    many.y = sin.(many.x) .+ 0.1 .* randn(MersenneTwister(1), 1200)
    band = layer_data(ggplot(many, @aes(x = x, y = y)) + geom_smooth(method="loess", span=0.3))
    @test nrow(band) > 0
    low, high = F.loess_interval(many.x, many.y, [5.0], [sin(5)], 0.3, 0.95)
    @test low[1] < sin(5) < high[1] && high[1] - low[1] < 0.1

    # a model that has no intervals
    struct Flat end
    GLM.predict(::Flat, new) = fill(2.0, nrow(new))
    ŷ, low, high = F.fit_model((f, d) -> Flat(), 1:3, 1:3, [1, 2]; level=0.95)
    @test ŷ == [2, 2] && all(isnan, low) && all(isnan, high)

    # boxes of one group, and with a width
    boxes = layer_data(ggplot(penguins, @aes(y = bill_length_mm)) + geom_boxplot(width=0.5))
    @test length(unique(boxes.x)) == 1
    @test axis(ggplot(penguins, @aes(y = bill_length_mm)) + geom_boxplot(width=0.5)).plots[1].kwargs[:gap] == 0

    # positions
    @test position_identity().name == "identity" && position_quasirandom(width=0.2).name == "quasirandom"
    @test fortify(penguins) == penguins
    @test (labs(x="a") + labs(y="b")) isa F.AxisOptions
    @test occursin("a statistic", sprint(show, MIME("text/plain"), stat_template("stat_nothing", d -> d; geom="point")))

    # plots on coordinates that are not straight
    @test plot_will_render(ggplot(DataFrame(x=1:3, y=[1, 10, 100]), @aes(x = x, y = y)) + geom_col() + scale_y_log10() + coord_polar())
    ring = Makie.Polygon(Point2f[(1, 1), (9, 1), (9, 9), (1, 9)], [Point2f[(3, 3), (5, 3), (5, 5)]])
    sf = DataFrame(geometry=[ring])
    @test plot_will_render(ggplot(sf, aes(geometry=:geometry)) + geom_sf())
end
