const _label_options = Dict(:x => :xlabel, :y => :ylabel, :title => :title, :subtitle => :subtitle, :caption => :caption,
    :tag => :tag, :alt => :alt, :alt_insight => :alt_insight, :dictionary => :dictionary)

"""
    labs(; x, y, title, subtitle, caption, tag, color, fill, size, ..., alt, alt_insight, dictionary)
    labs(plot::GGPlot; ...)
    xlab(label)
    ylab(label)
    ggtitle(title; subtitle)

Set the titles of the plot, its axes and its legends. `nothing` removes a title.

# Arguments

- `x`, `y`: titles of the axes
- `title`, `subtitle`, `caption`: text above and below the plot
- `tag`: text in the top left corner, such as "A" for the first of several plots
- `color` (or `colour`), `fill`, `size`, `shape`, ...: titles of legends
- `alt`, `alt_insight`: a description of the plot, or what a reader should learn from it. See [`get_alt_text`](@ref)
- `dictionary`: a `Dict` with titles for columns, which are used wherever the name of the column would be

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point()
p + labs(x = "Length (mm)", y = "Depth (mm)", color = "Species", title = "Bills of penguins")
p + labs(dictionary = Dict("bill_length_mm" => "Length (mm)"))
p + xlab("Length (mm)") + ggtitle("Bills of penguins", subtitle = "Palmer Station")
```
"""
function labs(; kwargs...)
    opt, legend = Dict{Symbol,Any}(), Dict()
    for (k, v) in kwargs
        if haskey(_label_options, k)
            opt[_label_options[k]] = something(v, k in (:alt, :alt_insight, :dictionary) ? Some(nothing) : "")
        else
            legend[get(_scale_names, k, k)] = Dict{Symbol,Any}(:name => v)
        end
    end
    return AxisOptions(opt, Dict(), legend)
end

labs(plot::GGPlot; kwargs...) = plot + labs(; kwargs...)

xlab(label) = labs(x=label)
ylab(label) = labs(y=label)
ggtitle(label; subtitle=nothing) = isnothing(subtitle) ? labs(title=label) : labs(title=label, subtitle=subtitle)
xlab(plot::GGPlot, label) = plot + xlab(label)
ylab(plot::GGPlot, label) = plot + ylab(label)
ggtitle(plot::GGPlot, label; subtitle=nothing) = plot + ggtitle(label; subtitle=subtitle)

@doc (@doc labs) xlab
@doc (@doc labs) ylab
@doc (@doc labs) ggtitle

# titles that were not chosen, for columns that are in the dictionary
function translate_title(dictionary, title)
    isnothing(dictionary) && return title
    return get(Dict(string(k) => v for (k, v) in dictionary), title, title)
end

"""
    get_labs(plot::GGPlot)

The titles of a plot, as a `Dict` with keys such as `:x`, `:title` and `:color`.
"""
function get_labs(plot::GGPlot)
    opt = plot.axis_options.opt
    dictionary = get(opt, :dictionary, nothing)
    found = Dict{Symbol,Any}()
    for layer_aes in vcat([plot.default_aes], [g.aes for g in plot.geoms]), (k, v) in layer_aes
        k in (:group, :geometry) && continue
        get!(found, k == :colour ? :color : k, translate_title(dictionary, aes_title(v, k)))
    end
    for (k, option) in _label_options
        haskey(opt, option) && k != :dictionary && (found[k] = k in (:x, :y) ? translate_title(dictionary, opt[option]) : opt[option])
    end
    for (k, scale) in _scale_names
        k != :colour && haskey(get(plot.axis_options.legend_options, scale, Dict()), :name) &&
            (found[k] = plot.axis_options.legend_options[scale][:name])
    end
    return found
end

"""
    get_alt_text(plot::GGPlot)

The description of a plot for people who can't see it, which is set with `labs(alt = ...)`. `alt` can also be a function
of the plot. With only `labs(alt_insight = ...)`, a sentence about the type of plot is added to it. The text is empty if
there is neither.
"""
function get_alt_text(plot::GGPlot)
    alt = get(plot.axis_options.opt, :alt, nothing)
    isnothing(alt) || return string(alt isa Function ? alt(plot) : alt)
    insight = get(plot.axis_options.opt, :alt_insight, nothing)
    isnothing(insight) && return ""
    titles = get_labs(plot)
    layers = unique(replace(string(g.args["geom_name"]), r"^(geom|stat)_" => "") for g in plot.geoms)
    title = get(titles, :title, "")
    axes = [titles[k] for k in (:y, :x) if haskey(titles, k) && titles[k] != ""]
    return string("A plot", title == "" ? "" : " titled \"$title\"", isempty(axes) ? "" : " showing $(join(axes, " against "))",
        isempty(layers) ? "" : " using $(join(layers, ", ", " and "))", ". ", insight)
end

@testitem "lims" setup=[TidierPlotsSetup] begin
    t = ggplot(penguins) +
        geom_point(@aes(x = bill_length_mm, y = bill_depth_mm))

    m_xlim = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]; limits=((30, 60), (nothing, nothing))
            )
        )
    )

    @test plot_images_equal(t + lims(x=(30, 60)), m_xlim)

    m_ylim = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]; limits=((nothing, nothing), (10, 25))
            )
        )
    )

    @test plot_images_equal(t + lims(y=(10, 25)), m_ylim)

    m_xylim = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]; limits=((30, 60), (10, 25))
            )
        )
    )

    @test plot_images_equal(t + lims(x=(30, 60), y=(10, 25)), m_xylim)

    lm = lims(ggplot(), x=(30, 60))

    @test lm.axis_options.opt == Dict(:x_limits => (30, 60))

    no_limits = lims()

    @test isempty(no_limits.opt)
end


@testitem "Labs" setup=[TidierPlotsSetup] begin
    t = ggplot(penguins) +
        geom_point(@aes(x = bill_length_mm, y = bill_depth_mm))

    m_title = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]; title="Title"
            )
        )
    )

    @test plot_images_equal(t + labs(title="Title"), m_title)

    m_xlab = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]; xlabel="X"
            )
        )
    )

    @test plot_images_equal(t + labs(x="X"), m_xlab)

    m_ylab = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]; ylabel="Y"
            )
        )
    )

    @test plot_images_equal(t + labs(y="Y"), m_ylab)

    m_xylab = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]; xlabel="X", ylabel="Y"
            )
        )
    )

    @test plot_images_equal(t + labs(x="X", y="Y"), m_xylab)

    m_xylab_title = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots=[
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm,
                        penguins.bill_depth_mm)
                ]; xlabel="X", ylabel="Y", title="Title"
            )
        )
    )

    @test plot_images_equal(t + labs(x="X", y="Y", title="Title"), m_xylab_title)

    l = labs(ggplot(), x="Test")

    @test l.axis_options.opt[:xlabel] == "Test"

end

# issue 242
@testitem "titles" setup=[TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point()
    opt(q) = q.axis_options.opt
    @test opt(p + xlab("X") + ylab("Y"))[:xlabel] == "X"
    @test opt(ylab(p, "Y"))[:ylabel] == "Y"
    @test opt(p + ggtitle("T", subtitle="S"))[:subtitle] == "S"
    @test !haskey(opt(p + ggtitle("T")), :subtitle)
    @test plot_images_equal(p + ggtitle("T"), p + labs(title="T"))

    # titles can be removed
    @test plot_images_equal(p + labs(x=nothing, color=nothing), p + labs(x="", color=""))
    @test plot_will_render(p + labs(x=nothing))

    # a tag
    tagged = TidierPlots.as_GridLayout(p + labs(tag="A"))
    @test tagged.content[1][2].kwargs[:text] == "A"
    @test plot_will_render(p + labs(tag="A", title="T", subtitle="S", caption="C"))
    @test plot_will_render(p + facet_wrap(:species) + labs(tag="A", title="T"))

    # titles for columns
    d = p + labs(dictionary=Dict("bill_length_mm" => "Length", :species => "Species"))
    @test get_labs(d)[:x] == "Length"
    @test get_labs(d)[:y] == "bill_depth_mm"
    @test get_labs(d)[:color] == "Species"
    @test plot_images_equal(d, p + labs(x="Length", color="Species"))
    @test get_labs(d + labs(color="Kind"))[:color] == "Kind"

    # descriptions
    @test get_alt_text(p) == ""
    @test get_alt_text(p + labs(alt="Bills")) == "Bills"
    @test get_alt_text(p + labs(alt=q -> "$(length(q.geoms)) layer")) == "1 layer"
    @test get_alt_text(p + ggtitle("Bills") + labs(alt_insight="Longer is not deeper.")) ==
          "A plot titled \"Bills\" showing bill_depth_mm against bill_length_mm using point. Longer is not deeper."
    @test plot_will_render(p + labs(alt="Bills", alt_insight="x"))
end
