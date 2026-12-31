# as issues are resolved, add tests here to make sure they stay fixed
# issue 167 - labs should be able to set legend names

@testitem "issue 167 regression check" setup=[TidierPlotsSetup] begin
    t = ggplot(penguins) + geom_point(aes(x=:bill_length_mm, y=:bill_depth_mm, color=:sex)) + labs(color="Sex") + scale_color_discrete(palette=:julia)
    f = TidierPlots.as_GridLayout(t)
    @test f.content[2][2].content[1][2].kwargs[:entrygroups][1][1] == "Sex" # The legend label should be "Sex"
end


@testsnippet IssueSetup begin
    first_axis(x) = x isa Makie.BlockSpec ? x : first_axis(x.content[1][2])
    axis_of(p) = first_axis(TidierPlots.as_GridLayout(p))
    layers(p, type) = [q for q in axis_of(p).plots if q.type == type]
    guide_of(p) = TidierPlots.as_GridLayout(p).content[2][2].content[1][2]
    # labels of the ticks between two values, as they are drawn
    function tick_labels(p, lo, hi)
        axis = axis_of(p)
        ticks, format = (get(axis.kwargs, k, Makie.automatic) for k in (:xticks, :xtickformat))
        return Makie.get_ticks(ticks, identity, format, lo, hi)[2]
    end
end

# issue 110 - bars can be labeled with their counts

@testitem "issue 110 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    movies = DataFrame(year=[2001, 2001, 2002, 2003, 2003, 2003])
    p = ggplot(movies) + geom_bar(aes(x=:year)) +
        geom_text(aes(x=:year, y=after_stat(:count), label=after_stat(:count)), stat="count")
    text = only(layers(p, :Text))
    @test text.args[1] == [2001, 2002, 2003]
    @test text.args[2] == [2, 1, 3]
    @test text.kwargs[:text] == ["2", "1", "3"]
end

# issue 140 - calculations in positional aes

@testitem "issue 140 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    df = DataFrame(a=[10, 20], b=[1, 2])
    for mapping in (@aes(a / 10, a + b), aes(:a => (a -> a ./ 10), [:a, :b] => ((a, b) -> a .+ b)))
        points = only(layers(ggplot(df) + geom_point(mapping), :Scatter))
        @test points.args[1] == [1, 2]
        @test points.args[2] == [11, 22]
    end
end

# issue 177 - the tests that were asked for are in test_scales.jl. Scales without enough values fail

@testitem "issue 177 regression check" setup=[TidierPlotsSetup] begin
    df = DataFrame(x=1:3, y=1:3, g=["a", "b", "c"])
    p = ggplot(df, aes(x=:x, y=:y, shape=:g)) + geom_point()
    @test plot_will_render(p + scale_shape(values=[:circle, :rect, :cross]))
    @test_throws "Too many unique values" draw_ggplot(p + scale_shape(values=[:circle, :rect]))
end

# issue 179 - more than one line on an axis with dates

@testitem "issue 179 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    dates = Date(2025, 1, 1) .+ Day.(0:4)
    df = DataFrame(d=repeat(dates, 2), y=1:10, g=repeat(["a", "b"], inner=5))
    grouped = ggplot(df, aes(x=:d, y=:y, color=:g)) + geom_line()
    separate = ggplot(df[1:5, :], aes(x=:d, y=:y)) + geom_line() + geom_line(df[6:10, :], aes(x=:d, y=:y))
    for p in (grouped, separate)
        lines = layers(p, :Lines)
        @test length(lines) == 2
        @test lines[1].args[1] == lines[2].args[1]
        @test diff(lines[1].args[1]) == ones(4) # days
        @test plot_will_render(p)
    end
end

# issue 185 - ticks at the center of the bars of a histogram

@testitem "issue 185 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    df = DataFrame(x=[0, 1, 1, 2, 2, 2, 3, 3, 4])
    p = ggplot(df, @aes(x = x))
    for g in (geom_histogram(binwidth=1, center=0), geom_histogram(bins=[-0.5, 0.5, 1.5, 2.5, 3.5, 4.5]))
        bars = only(layers(p + g, :BarPlot))
        @test bars.args[1] ≈ 0:4
        @test bars.args[2] == [1, 2, 3, 2, 1]
    end
end

# issue 186 - options that accept more than one type

@testitem "issue 186 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
    @test plot_will_render(p + geom_density_2d(breaks=5))
    for option in (:breaks, :levels)
        contour = only(layers(p + geom_density_2d(; option => [0.001, 0.005, 0.01]), :Contour))
        @test contour.kwargs[:levels] == [0.001, 0.005, 0.01]
    end
    tiles = ggplot(DataFrame(x=1:3, y=1:3, z=1:3), aes(x=:x, y=:y, z=:z))
    @test plot_will_render(tiles + geom_tile(colormap=ColorSchemes.thermal, colorscale=log10))
    h = ggplot(penguins, @aes(x = bill_length_mm))
    @test length(only(layers(h + geom_histogram(bins=5), :BarPlot)).args[1]) == 5
    @test length(only(layers(h + geom_histogram(bins=[30, 45, 60]), :BarPlot)).args[1]) == 2
end

# issues 191 and 213 - geom_smooth draws a line for each color, with or without a band

@testitem "issues 191 and 213 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point(alpha=0.5)
    for (smooth, bands) in (geom_smooth() => 0, geom_smooth(se=true) => 3,
        geom_smooth(method="lm") => 3, geom_smooth(method="lm", se=false) => 0)
        lines = layers(p + smooth, :Lines)
        @test length(lines) == 3
        @test length(unique(string(l.kwargs[:color]) for l in lines)) == 3
        @test length(layers(p + smooth, :Band)) == bands
        # each line covers the data of its own species
        ranges = [extrema(g.bill_length_mm) for g in groupby(penguins, :species)]
        drawn = sort([extrema(l.args[1]) for l in lines])
        @test first.(drawn) ≈ first.(sort(ranges))
        @test last.(drawn) ≈ last.(sort(ranges))
    end
end

# issue 194 - after_stat

@testitem "issue 194 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    df = DataFrame(x=[1.0, 1, 2, 3])
    density = only(layers(ggplot(df, @aes(x = x, y = after_stat(density))) + geom_histogram(bins=[0.5, 1.5, 3.5]), :BarPlot))
    @test density.args[2] == [0.5, 0.25]
    share = only(layers(ggplot(df, @aes(x = x, y = after_stat(count / sum(count)))) + geom_bar(), :BarPlot))
    @test share.args[2] == [0.5, 0.25, 0.25]
end

# issue 196 - geom_jitter

@testitem "issue 196 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    df = DataFrame(x=repeat(["a", "b"], inner=50), y=repeat([1.0, 2.0], 50))
    points = only(layers(ggplot(df, aes(x=:x, y=:y)) + geom_jitter(width=0.2, height=0, seed=1), :Scatter))
    moved = points.args[1] .- repeat([1, 2], inner=50)
    @test all(abs.(moved) .<= 0.2)
    @test length(unique(moved)) > 50
    @test points.args[2] == df.y
end

# issue 199 - geom_abline

@testitem "issue 199 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    p = ggplot(DataFrame(x=1:3, y=1:3), aes(x=:x, y=:y)) + geom_point() + geom_abline(slope=2, intercept=-1)
    line = only(layers(p, :ABLines))
    @test only(line.args[1]) == -1
    @test only(line.args[2]) == 2
    @test plot_will_render(p)
end

# issue 202 - points that are spread out by their density

@testitem "issue 202 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    y = randn(MersenneTwister(1), 300) .* repeat([0.5, 1, 1.5], 100)
    p = ggplot(DataFrame(x=repeat(["A", "B", "C"], 100), y=y), aes(x=:x, y=:y)) + geom_quasirandom()
    points = only(layers(p, :Scatter))
    moved = points.args[1] .- repeat(1:3, 100)
    @test all(abs.(moved) .<= 0.4)
    @test length(unique(moved)) > 200
    @test points.args[2] == y
    @test plot_images_equal(p, p) # not random
end

# issue 210 - the colors of geom_tile are explained by a colorbar

@testitem "issue 210 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    df = DataFrame(x=repeat(1:3, 3), y=repeat(1:3, inner=3), z=0:8)
    p = ggplot(df, @aes(x = x, y = y, z = z)) + geom_tile()
    @test guide_of(p).type == :Colorbar
    @test guide_of(p).kwargs[:label] == "z"
    @test guide_of(p).kwargs[:limits] == (0, 8)
end

# issue 211 - dates on the x axis are not written as numbers

@testitem "issue 211 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    df = DataFrame(d=Date(2020, 1, 1) .+ Day.(0:9), y=1:10)
    p = ggplot(df, aes(x=:d, y=:y)) + geom_point()
    x = only(layers(p, :Scatter)).args[1]
    @test tick_labels(p, extrema(x)...) == ["2020-01-01", "2020-01-03", "2020-01-05", "2020-01-07", "2020-01-09"]
    # curves are calculated correctly this far from zero
    line = only(layers(p + geom_smooth(), :Lines))
    @test line.args[2] ≈ range(1, 10, length=200) rtol = 1e-6
end

# issue 236 - calculations in geom_segment and geom_rect

@testitem "issue 236 regression check" setup=[TidierPlotsSetup, IssueSetup] begin
    cars = DataFrame(wt=[2.0, 3.0], mpg=[20.0, 15.0], hp=[100.0, 150.0])
    start = ggplot(cars, @aes(x = wt, y = mpg))
    ends = ([2.0, 2.1, 3.0, 3.1], [20.0, 20.0, 15.0, 15.0])
    for mapping in (@aes(xend = wt + 0.1, yend = mpg),
                    aes(xend = :wt => (x -> x .+ 0.1), yend = :mpg),
                    aes(xend = [:wt] => (x -> x .+ 0.1), yend = :mpg))
        segs = only(layers(start + geom_segment(mapping), :LineSegments))
        @test collect(segs.args[1]) == ends[1]
        @test collect(segs.args[2]) == ends[2]
    end
    # a calculation can use more than one column, and can also be the start of the segment
    both = only(layers(start + geom_segment(@aes(xend = wt + hp / 100, yend = mpg)), :LineSegments))
    @test collect(both.args[1]) == [2.0, 3.0, 3.0, 4.5]
    moved = only(layers(ggplot(cars, @aes(x = wt + 0.1, y = mpg, xend = wt, yend = mpg)) + geom_segment(), :LineSegments))
    @test collect(moved.args[1]) == [2.1, 2.0, 3.1, 3.0]

    df = DataFrame(x=[0.0, 1.0], y=[0.0, 1.0])
    corners = [[Point2f(0, 0), Point2f(1, 0), Point2f(1, 1), Point2f(0, 1)],
               [Point2f(1, 1), Point2f(2, 1), Point2f(2, 2), Point2f(1, 2)]]
    for mapping in (@aes(xmin = x, xmax = x + 1, ymin = y, ymax = y + 1),
                    aes(xmin = :x, xmax = :x => (v -> v .+ 1), ymin = :y, ymax = :y => (v -> v .+ 1)))
        rects = layers(ggplot(df) + geom_rect(mapping), :Poly)
        @test length(rects) == 2
        @test collect(rects[1].args[1]) == corners[1]
        @test collect(rects[2].args[1]) == corners[2]
    end
    # a calculation has to return one value for each row, as in the other geoms
    short = v -> v[1:1]
    long = v -> vcat(v, v)
    @test_throws "different from number of rows" TidierPlots.as_GridLayout(
        start + geom_segment(aes(xend = :wt => short, yend = :mpg)))
    @test_throws "different from number of rows" TidierPlots.as_GridLayout(
        start + geom_segment(aes(xend = :wt => long, yend = :mpg)))
    @test_throws "different from number of rows" TidierPlots.as_GridLayout(
        ggplot(df) + geom_rect(aes(xmin = :x, xmax = :x => short, ymin = :y, ymax = :y)))
    @test_throws "different from number of rows" TidierPlots.as_GridLayout(
        ggplot(df) + geom_rect(aes(xmin = :x, xmax = :x => long, ymin = :y, ymax = :y)))
end
