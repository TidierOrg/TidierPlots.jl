# the names used by ggplot2, as Makie line styles. Numbers are where dashes start and stop,
# in multiples of the line width
const _linetype_names = Dict{String,Any}(
    "blank" => Makie.Linestyle([0.0, 0.0001, 1000.0]),
    "solid" => :solid,
    "dashed" => Makie.Linestyle([0.0, 4.0, 8.0]),
    "dotted" => Makie.Linestyle([0.0, 1.0, 4.0]),
    "dotdash" => Makie.Linestyle([0.0, 1.0, 4.0, 8.0, 11.0]),
    "longdash" => Makie.Linestyle([0.0, 7.0, 10.0]),
    "twodash" => Makie.Linestyle([0.0, 2.0, 4.0, 10.0, 12.0]))

to_linestyle(x) = x
to_linestyle(x::AbstractString) = get(_linetype_names, x, Symbol(x))

const _default_linetypes = to_linestyle.(["solid", "dashed", "longdash", "twodash", "dotted", "dotdash"])

function linetype_scale_to_ggoptions(args_dict::Dict)
    styles = length(args_dict[:values]) > 0 ? to_linestyle.(args_dict[:values]) : _default_linetypes

    function linetype_lookup_discrete(input)
        n = length(unique(input))
        n > length(styles) && throw(ArgumentError(
            "Too many unique values for linetype scale. ($n values, $(length(styles)) line types)"))
        return Any[styles[i] for i in levelcode.(CategoricalArray(input))]
    end

    return AxisOptions(
        Dict(),
        Dict{Symbol,Function}(:linestyle => linetype_lookup_discrete),
        Dict(:linestyle => merge(Dict(:guide => :legend), args_dict))
    )
end

"""
    scale_linetype(; values = [...], name = ...)
    scale_linetype_manual(; ...)

Choose the line types used for the values of a column mapped to `linetype`. Line types can be
ggplot2 names (`"solid"`, `"dashed"`, `"dotted"`, `"dotdash"`, `"longdash"`, `"twodash"`) or
anything Makie accepts as a `linestyle`.
"""
scale_linetype = color_scale_template("linetype", linetype_scale_to_ggoptions, "discrete";
    known=[_guide_scale_options; :values], isvalue=x -> !(x isa AbstractString) || haskey(_linetype_names, x))
scale_linetype_manual = scale_linetype

@testitem "linetype scale" setup=[TidierPlotsSetup] begin
    s = scale_linetype(values=["solid", :dash])
    @test s.palette[:linestyle](["a", "b"]) == [:solid, :dash]
    @test_throws ArgumentError s.palette[:linestyle](["a", "b", "c"])
    df = DataFrame(x=[1, 2, 1, 2], y=[1, 2, 2, 1], g=["a", "a", "b", "b"])
    p = ggplot(df, aes(x=:x, y=:y, linetype=:g)) + geom_line()
    @test plot_will_render(p)
    @test plot_will_render(p + scale_linetype(values=["dashed", "twodash"], name="Type"))
    @test plot_will_render(ggplot(df, aes(x=:x, y=:y, group=:g)) + geom_line(linetype="longdash"))
end
