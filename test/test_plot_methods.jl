# every function that is added to a plot can also have the plot as its first argument, for pipes and chains

@testitem "functions with a plot as the first argument" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    # the same specification means the same plot
    function spec(p)
        axis = find_axis(TidierPlots.as_GridLayout(p))
        return (sort(collect(keys(axis.kwargs))), [(q.type, q.args, sort(collect(keys(q.kwargs)))) for q in axis.plots], [axis.kwargs[k] for k in (:xlabel, :ylabel, :title, :limits) if haskey(axis.kwargs, k)])
    end
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point()
    area = Makie.Polygon(Point2f[(35, 15), (45, 15), (40, 20)])
    for (f, args, kwargs) in (
        (annotate, ("text",), (x=40, y=15, label="here")),
        (annotation_custom, (p,), (xmin=35, xmax=40, ymin=15, ymax=17)),
        (annotation_logticks, (), (;)),
        (annotation_map, (area,), (;)),
        (annotation_borders, (area,), (;)),
        (coord_quickmap, (), (;)),
        (coord_transform, (), (x="log10",)),
        (expand_limits, (), (x=100,)),
        (geom_function, (), (fun=sqrt,)),
        (stat_function, (), (fun=sqrt,)),
        (geom_rug, (), (;)),
        (stat_identity, (), (;)),
        (guides, (), (x="none",)),
        (theme, (), (axis_title=element_blank(),)),
        (xlab, ("x",), (;)), (ylab, ("y",), (;)), (ggtitle, ("title",), (subtitle="s",)),
        (xlim, (30, 50), (;)), (ylim, (10, 20), (;)))
        @test spec(f(p, args...; kwargs...)) == spec(p + f(args...; kwargs...))
    end
    @test length(find_axis(TidierPlots.as_GridLayout(coord_map(p))).plots) == length(find_axis(TidierPlots.as_GridLayout(p + coord_map())).plots)

    colors = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point()
    values = Dict("Adelie" => "red", "Chinstrap" => "blue", "Gentoo" => "black")
    @test layer_data(scale_discrete_manual(colors, "color"; values=values)).color == layer_data(colors + scale_color_manual(values=values)).color
    @test layer_data(scale_color_viridis_d(colors)).color == layer_data(colors + scale_color_viridis_d()).color

    groups = ggplot(penguins, @aes(x = species, y = bill_depth_mm))
    @test spec(geom_violin(groups))[1] == spec(groups + geom_violin())[1]

    squares = DataFrame(geometry=[area])
    map_ = ggplot(squares, aes(geometry=:geometry)) + geom_sf()
    @test length(find_axis(TidierPlots.as_GridLayout(stat_sf_coordinates(coord_sf(map_)))).plots) == 2

    # grids of plots
    @test draw_ggplot(p + p) isa Makie.FigureAxisPlot || draw_ggplot(p + p) isa Makie.Figure
    set_last_plot(p)
    @test nrow(layer_data(1)) == nrow(penguins)
end
