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
function to_linestyle(x::AbstractString)
    haskey(_linetype_names, x) && return _linetype_names[x]
    # the lengths of dashes and gaps, as hexadecimal digits
    occursin(r"^([1-9A-Fa-f]{2}){1,4}$", x) && return Makie.Linestyle([0.0; cumsum(parse.(Int, collect(x); base=16))])
    return Symbol(x)
end
const _linetype_numbers = ("blank", "solid", "dashed", "dotted", "dotdash", "longdash", "twodash")
function to_linestyle(x::Integer)
    0 <= x <= 6 || throw(ArgumentError("The numbers of line types are 0 to 6, not $x"))
    return to_linestyle(_linetype_numbers[x+1])
end

const _default_linetypes = to_linestyle.(["solid", "dashed", "longdash", "twodash", "dotted", "dotdash"])

"""
    scale_linetype(; values = [...], name = ...)

Choose the line types used for the values of a column mapped to `linetype`. Line types can be
ggplot2 names (`"solid"`, `"dashed"`, `"dotted"`, `"dotdash"`, `"longdash"`, `"twodash"`), numbers (1 to 6 for solid, dashed, dotted,
dotdash, longdash and twodash, and 0 for no line), strings of hexadecimal digits with the lengths of dashes and gaps (such as
`"44"` or `"1343"`), or anything Makie accepts as a `linestyle`.
"""
scale_linetype = aesthetic_scale_template("linetype", "discrete"; known=[:values],
    isvalue=x -> !(x isa AbstractString) || !(to_linestyle(x) isa Symbol) || haskey(_linetype_names, x))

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
