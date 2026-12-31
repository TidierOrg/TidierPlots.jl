# the plot that was made, changed or drawn last
const _last_plot = Ref{Any}(nothing)
remember_plot(p) = (_last_plot[] = p)

"""
    last_plot()
    get_last_plot()
    set_last_plot(plot)

The plot that was made, changed or drawn last, which is the one that [`ggsave`](@ref) saves if it gets no plot.
"""
function last_plot()
    isnothing(_last_plot[]) && throw(ArgumentError("There is no plot yet."))
    return _last_plot[]
end
const get_last_plot = last_plot
set_last_plot(plot::Union{GGPlot,GGPlotGrid}) = remember_plot(plot)
@doc (@doc last_plot) set_last_plot

const _dpi_names = Dict("retina" => 320, "print" => 300, "screen" => 72)
const _devices = ("png", "pdf", "svg", "eps")

"""
    ggsave(path, plot = last_plot(); width, height, units = "px", dpi, scale = 2, device, bg, create_dir = false)
    ggsave(plot, path; ...)

Save a plot, or several plots that were put together, as a file. The end of the name chooses the type of the file: png, pdf, svg or eps.

# Arguments

- `width`, `height`: the size, either both or none of them
- `units`: "px", "in", "cm" or "mm". There are 96 pixels in an inch, and this is also the unit of the sizes of text and lines. A picture is larger than this
  number of pixels by the factor `scale`
- `dpi`: dots per inch of a picture. A number, "retina" (320), "print" (300) or "screen" (72). It replaces `scale`, which is `dpi / 96`
- `device`: the type of the file, if the end of the name does not say it
- `bg`: the color of the background, such as "white" or "transparent"
- `create_dir`: whether to make the directory if it does not exist

# Examples

```julia
penguins = penguins_data();
ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point()
ggsave("penguins.png")
ggsave("penguins.pdf", width = 12, height = 8, units = "cm")
ggsave("figures/penguins.png", width = 6, height = 4, units = "in", dpi = 300, create_dir = true)
```
"""
function ggsave(path::AbstractString, plot::Union{GGPlot,GGPlotGrid}=last_plot();
    scale=2, height=nothing, width=nothing, units="px", dpi=nothing, device=nothing, bg=nothing, create_dir=false)

    if xor(isnothing(height), isnothing(width))
        throw(ArgumentError("Specify either: both height and width OR neither height nor width."))
    end
    string(units) in ("px", "in", "cm", "mm") || throw(ArgumentError("units should be \"px\", \"in\", \"cm\" or \"mm\", not \"$units\""))
    if !isnothing(dpi)
        dpi isa Real || haskey(_dpi_names, string(dpi)) || throw(ArgumentError("dpi should be a number, \"retina\", \"print\" or \"screen\", not \"$dpi\""))
        scale = (dpi isa Real ? dpi : _dpi_names[string(dpi)]) / 96
    end
    type = isnothing(device) ? lowercase(lstrip(last(splitext(path)), '.')) : lowercase(string(device))
    type in _devices || throw(ArgumentError("$(type == "" ? "The file has no type" : "Files can't have the type \"$type\""). Use one of $(join(_devices, ", "))."))
    folder = dirname(path)
    if folder != "" && !isdir(folder)
        create_dir || throw(ArgumentError("The directory \"$folder\" does not exist. Use create_dir = true to make it."))
        mkpath(folder)
    end

    # does not support different themes per plot in a grid
    theme = plot isa GGPlotGrid ? plot.plots[1].theme : plot.theme
    options = figure_options(plot)
    isnothing(bg) || (options[:backgroundcolor] = bg)
    isnothing(height) || (options[:size] = round.(Int, _size_units[string(units)] .* (width, height)))
    figure = with_theme(theme) do
        Makie.plot(plot isa GGPlotGrid ? plot.grid : as_GridLayout(plot), figure=(; options...))
    end
    # Makie needs the type in the name of the file
    if lowercase(last(splitext(path))) == "." * type
        save(path, figure; px_per_unit=scale)
    else
        mktempdir() do dir
            file = joinpath(dir, "plot." * type)
            save(file, figure; px_per_unit=scale)
            cp(file, path; force=true)
        end
    end
    remember_plot(plot)
    return path
end

ggsave(plot::Union{GGPlot,GGPlotGrid}, path::AbstractString; kwargs...) = ggsave(path, plot; kwargs...)

@testitem "ggsave" begin
    using DataFrames

    plot = ggplot()
    path = tempname() * ".png"
    @test_throws ArgumentError ggsave(plot, path; height = 100)
    @test_throws ArgumentError ggsave(plot, path; width = 100)

    @test_nowarn ggsave(plot, path)
    @test_nowarn ggsave(path, plot)
    @test_nowarn ggsave(plot, path; height = 100, width = 100)

    g1 = ggplot(DataFrame(x = [1,3], y = [1,3])) +
        geom_point(aes(x = :x, y = :y))
    g2 = ggplot(DataFrame(x = [1,2], y = [1,2])) +
        geom_point(aes(x = :x, y = :y))

    gg = g1 + g2

    @test_nowarn draw_ggplot(gg, (300, 300))
end

# issue 259
@testitem "units and types of saved files" setup=[TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(body_mass_g, bill_length_mm)) + geom_point()
    @test last_plot() === p
    mktempdir() do dir
        saved(name; kwargs...) = Images.load(ggsave(joinpath(dir, name); kwargs...))
        @test size(saved("a.png", width=2, height=1, units="in", dpi=150)) == (150, 300)
        @test size(saved("a.png", width=2.54, height=5.08, units="cm", dpi="print")) == (600, 300)
        @test size(saved("a.png", width=200, height=100)) == (200, 400)
        @test size(saved("a.png", width=200, height=100, dpi=96)) == (100, 200)
        clear = saved("a.png", width=200, height=100, bg="transparent")
        @test Images.alpha(clear[1, 1]) == 0
        @test RGB(saved("a.png", width=200, height=100, bg="red")[1, 1]) == RGB(1, 0, 0)

        file = ggsave(joinpath(dir, "a.pdf"); width=2, height=1, units="in")
        @test startswith(read(file, String), "%PDF")
        @test startswith(read(ggsave(joinpath(dir, "plot.data"); device="pdf"), String), "%PDF")
        @test occursin("<svg", read(ggsave(joinpath(dir, "a.svg")), String))

        new = joinpath(dir, "new", "a.png")
        @test_throws "does not exist" ggsave(new)
        @test isfile(ggsave(new; create_dir=true))
        @test_throws "no type" ggsave(joinpath(dir, "a"))
        @test_throws "type \"doc\"" ggsave(joinpath(dir, "a.doc"))
        @test_throws ArgumentError ggsave(joinpath(dir, "a.png"); units="miles", width=1, height=1)
        @test_throws ArgumentError ggsave(joinpath(dir, "a.png"); dpi="nope")

        both = p + p
        @test last_plot() === both
        ggsave(joinpath(dir, "b.png"), both)
        @test last_plot() === both
        set_last_plot(p)
        @test get_last_plot() === p
    end
end
