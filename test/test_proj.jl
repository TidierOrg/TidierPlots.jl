# issue 223. This needs Proj.jl, which is only installed for tests
@testitem "maps with reference systems" setup=[TidierPlotsSetup, MapSetup] begin
    using Proj
    with_crs(geometry, crs) = GI.Wrappers.Polygon([[Tuple(p) for p in GI.getpoint(GI.getexterior(geometry))]]; crs)
    box = DataFrame(name=["a", "b"], geometry=[GI.Polygon([square(0, 50, 3)]; crs=(; val=(4326,))), GI.Polygon([square(3, 50, 3)]; crs=(; val=(4326,)))])
    p = ggplot(box) + geom_sf()
    mercator = TidierPlots.crs_transformation("EPSG:4326", "EPSG:3857")
    q = p + coord_sf(crs=3857)
    shapes(q) = only(l for l in drawn(q) if l.type == :Poly).args[1]
    @test first(shapes(q)).exterior[2] ≈ mercator((3, 50))
    x, y = axis_of(q).kwargs[:xticks], axis_of(q).kwargs[:yticks]
    @test "2°E" in x[2] && all(endswith("°N"), y[2])
    @test x[1][findfirst(==("2°E"), x[2])] ≈ mercator((2, 0))[1] rtol = 1e-3
    @test axis_of(q).kwargs[:aspect] == DataAspect()

    # other layers
    points = q + geom_point(aes(x=:x, y=:y), data=DataFrame(x=[3], y=[50]), inherit_aes=false)
    at(q) = only(l for l in drawn(q) if l.type == :Scatter).args
    @test at(points)[1] == [3]
    degrees = points + coord_sf(crs=3857, default_crs=4326)
    @test [first.(at(degrees)[1]); first.(at(degrees)[end])] |> !isempty
    @test Point2f(at(degrees)[1][1], at(degrees)[2][1]) ≈ mercator((3, 50))
    @test plot_will_render(degrees)
    zoomed = axis_of(points + coord_sf(crs=3857, default_crs=4326, xlim=(1, 4), ylim=(50, 52))).kwargs[:limits]
    @test zoomed[1][1] ≈ mercator((1, 50))[1] rtol = 0.01
    @test_throws ArgumentError axis_of(points + coord_sf(crs=3857, default_crs=4326, xlim=(1, 4)))

    # layers with different systems
    moved = DataFrame(geometry=[GI.Polygon([[Tuple(mercator(c)) for c in square(0, 50, 3)]]; crs=(; val=(3857,)))])
    both = p + geom_sf(data=moved, fill="red") + coord_sf()
    a, b = [l.args[1] for l in drawn(both) if l.type == :Poly]
    @test a[1].exterior ≈ b[1].exterior
    @test axis_of(both).kwargs[:xtickformat]([1]) == ["1°E"]

    for crs in ("+proj=moll", "+proj=robin", 3035, "+proj=ortho +lat_0=50 +lon_0=3")
        @test plot_will_render(p + geom_sf_text(@aes(label = name)) + coord_sf(; crs))
        @test plot_will_render(p + coord_sf(; crs) + facet_wrap(:name) + theme(panel_grid=element_line(colour="red")))
    end
    globe = DataFrame(geometry=[GI.LineString([(l, 0) for l in -170:10:170]; crs=(; val=(4326,)))])
    @test plot_will_render(ggplot(globe) + geom_sf() + coord_sf(crs="+proj=robin"))
    @test plot_will_render(p + coord_sf(crs=3857, datum=nothing))
end
