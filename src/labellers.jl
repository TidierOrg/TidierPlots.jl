# the text on the strips of facets

struct Labeller
    # turns the names and the values (as text) of all variables of a strip into a line of text for each of them
    f::Function
    multi_line::Bool
end
(l::Labeller)(names_, values_) = l.multi_line ? l.f(names_, values_) : Any[_join_text(l.f(names_, values_), ", ")]

_join_text(texts, by) = all(t -> t isa AbstractString, texts) ? join(texts, by) :
                        Makie.rich(Iterators.flatten((i == 1 ? (t,) : (by, t)) for (i, t) in enumerate(texts))...)

"""
    label_value(; multi_line = true)
    label_both(; multi_line = true, sep = ": ")
    label_context(; multi_line = true, sep = ": ")

How the strips of facets are labelled, for the `labeller` argument of [`facet_wrap`](@ref) and [`facet_grid`](@ref).

- `label_value`: only the value, which is the default
- `label_both`: the name of the variable and the value
- `label_context`: like `label_value` for one variable, and like `label_both` for several of them

With `multi_line = false`, the labels of several variables are on one line.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()

p + facet_grid(:sex, :species, labeller = label_both)
p + facet_wrap([:sex, :species], labeller = label_both(multi_line = false))
```
"""
label_value(; multi_line=true) = Labeller((names_, values_) -> collect(Any, values_), multi_line)

label_both(; multi_line=true, sep=": ") = Labeller(function (names_, values_)
    multi_line && return Any[string(n, sep, v) for (n, v) in zip(names_, values_)]
    return Any[join(names_, ", ") * sep * join(values_, ", ")]
end, multi_line)

label_context(; multi_line=true, sep=": ") =
    Labeller((names_, values_) -> (length(values_) == 1 ? label_value() : label_both(; multi_line, sep)).f(names_, values_), multi_line)

@doc (@doc label_value) label_both
@doc (@doc label_value) label_context

"""
    label_wrap_gen(width = 25; multi_line = true)

Labels for facets that are divided into lines of at most `width` characters, for the `labeller` argument of [`facet_wrap`](@ref) and
[`facet_grid`](@ref).
"""
label_wrap_gen(width::Integer=25; multi_line=true) = Labeller((names_, values_) -> Any[wrap_text(v, width) for v in values_], multi_line)

function wrap_text(text, width)
    lines = [""]
    for word in split(text)
        if isempty(lines[end])
            lines[end] = word
        elseif length(lines[end]) + 1 + length(word) <= width
            lines[end] *= " " * word
        else
            push!(lines, word)
        end
    end
    return join(lines, "\n")
end

const _labellers = Dict{String,Function}("value" => label_value, "both" => label_both, "context" => label_context, "wrap_gen" => label_wrap_gen)

"""
    as_labeller(x; multi_line = true)

Turns `x` into a labeller for facets. It is one of

- a `Dict` with a label for each value. Values that are not in it are their own label
- a function that turns a value into a label, such as `uppercase`. Functions that need all values at once also work
- the name of a labeller, such as "label_both"

The `labeller` argument of [`facet_wrap`](@ref) and [`facet_grid`](@ref) uses this for everything that is not a labeller already.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()

p + facet_wrap(:sex, labeller = as_labeller(Dict("male" => "Males", "female" => "Females")))
p + facet_wrap(:species, labeller = uppercase)
```
"""
function as_labeller(x; multi_line=true)
    x isa Labeller && return x
    any(==(x), values(_labellers)) && return x(; multi_line)
    if x isa Union{AbstractString,Symbol}
        name = replace(string(x), r"^label_" => "")
        haskey(_labellers, name) || throw(ArgumentError("There is no labeller \"$x\". Use $(join(repr.("label_" .* sort(collect(keys(_labellers)))), ", ")), a Dict or a function."))
        return _labellers[name](; multi_line)
    elseif x isa AbstractDict || x isa AbstractVector{<:Pair}
        texts = Dict(_facet_label(k) => v for (k, v) in x)
        return Labeller((_, values_) -> Any[get(texts, v, v) for v in values_], multi_line)
    elseif x isa Function
        return Labeller((_, values_) -> Any[_call_labeller(x, v) for v in values_], multi_line)
    end
    throw(ArgumentError("labeller should be a labeller such as label_both, a Dict or a function, not a $(typeof(x))"))
end

function _call_labeller(f, value)
    out = try
        applicable(f, value) ? f(value) : f([value])
    catch e
        # functions for the labels of scales use numbers, or a vector
        e isa MethodError || rethrow()
        number = tryparse(Float64, value)
        isnothing(number) ? f([value]) : applicable(f, number) ? f(number) : f([number])
    end
    return out isa AbstractVector ? only(out) : out
end

"""
    labeller(; rows, cols, default = label_value, multi_line = true, ...)

Use different labels for each variable of facets. Everything that [`as_labeller`](@ref) accepts can be used.

# Arguments

- the names of variables
- `rows`, `cols`: for all variables of the rows or columns of [`facet_grid`](@ref)
- `default`: for all other variables

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()

p + facet_grid(:sex, :species, labeller = labeller(sex = Dict("male" => "Males", "female" => "Females"), species = label_both))
p + facet_grid(:sex, :species, labeller = labeller(rows = label_both))
```
"""
labeller(; rows=nothing, cols=nothing, default=label_value, multi_line=true, kwargs...) =
    SideLabeller(rows, cols, as_labeller(default), Dict{String,Labeller}(string(k) => as_labeller(v) for (k, v) in kwargs), multi_line)

struct SideLabeller
    rows::Any
    cols::Any
    default::Labeller
    variables::Dict{String,Labeller}
    multi_line::Bool
end

# the labeller of the rows or columns
side_labeller(x, _) = as_labeller(x)
function side_labeller(l::SideLabeller, side)
    given = getfield(l, side)
    if !isnothing(given)
        return as_labeller(given; multi_line=l.multi_line)
    end
    return Labeller((names_, values_) -> Any[only(get(l.variables, n, l.default).f([n], [v])) for (n, v) in zip(names_, values_)], l.multi_line)
end

"""
Internal function. The text of a strip.
"""
strip_text(labeller, side, variables, values_) = _join_text(side_labeller(labeller, side)([v.name for v in variables], collect(values_)), "\n")

# issue 254
@testitem "labellers" setup=[TidierPlotsSetup] begin
    text(l, names_=["cyl"], values_=["4"], side=:cols) = TidierPlots.strip_text(l, side, [TidierPlots.FacetVar(Symbol(n)) for n in names_], values_)
    two = (["cyl", "drv"], ["4", "f"])
    @test text(label_value) == "4" && text(label_value(), two...) == "4\nf"
    @test text(label_both) == "cyl: 4" == text("label_both") == text("both")
    @test text(label_both, two...) == "cyl: 4\ndrv: f"
    @test text(label_both(multi_line=false), two...) == "cyl, drv: 4, f"
    @test text(label_value(multi_line=false), two...) == "4, f"
    @test text(label_both(sep="=")) == "cyl=4"
    @test text(label_context) == "4" && text(label_context, two...) == "cyl: 4\ndrv: f"
    @test text(Dict("4" => "four"), two...) == "four\nf"
    @test text(as_labeller(Dict(4 => "four"))) == "four"
    @test text(uppercase, two...) == "4\nF"
    @test text(v -> "n = " * v) == "n = 4"
    @test text(label_wrap_gen(10), ["x"], ["a long label with words"]) == "a long\nlabel with\nwords"
    @test text(labeller(cyl=label_both, drv=Dict("f" => "front")), two...) == "cyl: 4\nfront"
    @test text(labeller(rows=label_both), two...) == "4\nf"
    @test text(labeller(rows=label_both), two..., :rows) == "cyl: 4\ndrv: f"
    @test text(labeller(default=label_both, multi_line=false), two...) == "cyl: 4, drv: f"
    @test text(Dict("4" => Makie.rich("four", color=:red)), two...) isa Makie.RichText
    @test text(label_currency()) == only([label_currency()(4)])
    @test_throws ArgumentError text("nope")
    @test_throws ArgumentError text(3)

    p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm)) + geom_point()
    strips(f) = Set(c[2].kwargs[:text] for c in TidierPlots.as_GridLayout(p + f).content[1][2].content if c[2].type == :Label)
    @test strips(facet_wrap(:sex, labeller=label_both)) == Set(["sex: male", "sex: female"])
    @test "Species: Adelie" in strips(facet_grid(vars(Species=:species), :sex, labeller=label_both))
    @test plot_will_render(p + facet_grid(:sex, :species, labeller=labeller(sex=Dict("male" => Makie.rich("M", font=:bold)))))
end
