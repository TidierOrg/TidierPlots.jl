# the places of text: numbers from 0 to 1, or their names
const _justifications = Dict("left" => 0.0, "right" => 1.0, "center" => 0.5, "centre" => 0.5, "middle" => 0.5, "bottom" => 0.0, "top" => 1.0)

# `position` is where the text is on its axis, from 0 to 1
function justification(v, position)
    v isa Real && return Float64(v)
    name = string(v)
    if name in ("inward", "outward")
        side = abs(position - 0.5) < 1e-3 ? 0.5 : position < 0.5 ? 0.0 : 1.0
        return name == "inward" ? side : 1 - side
    end
    return get(_justifications, name) do
        throw(ArgumentError("\"$name\" is not a justification. Use a number, \"left\", \"center\", \"right\", \"top\", \"bottom\", \"inward\" or \"outward\""))
    end
end

const _font_faces = Dict("plain" => :regular, "regular" => :regular, "1" => :regular, "bold" => :bold, "2" => :bold,
    "italic" => :italic, "3" => :italic, "bold.italic" => :bold_italic, "bold_italic" => :bold_italic, "4" => :bold_italic)
const _font_families = Dict(
    "serif" => ["DejaVu Serif", "Liberation Serif", "Times New Roman", "Noto Serif", "Georgia", "Times"],
    "mono" => ["DejaVu Sans Mono", "Liberation Mono", "Courier New", "Noto Sans Mono", "Menlo", "Courier"])

# the first of these fonts that is installed
function font_family(name)
    haskey(_font_families, name) || return name
    choices = _font_families[name]
    i = findfirst(choices) do family
        font = Makie.FreeTypeAbstraction.findfont(family)
        !isnothing(font) && font.family_name == family
    end
    return choices[something(i, 1)]
end

function font_face(face)
    return get(_font_faces, string(face)) do
        throw(ArgumentError("There is no fontface \"$face\". Use \"plain\", \"bold\", \"italic\" or \"bold.italic\""))
    end
end

# a font for Makie. The fonts of the theme have a name, and other ones are found by their family
function text_font(family, face)
    face = font_face(something(face, "plain"))
    family = something(family, "")
    family in ("", "sans") && return face
    suffix = Dict(:regular => "", :bold => " Bold", :italic => " Italic", :bold_italic => " Bold Italic")[face]
    return string(font_family(string(family)), suffix)
end

const _size_units = Dict("px" => 1.0, "pt" => 4 / 3, "mm" => 96 / 25.4, "cm" => 96 / 2.54, "in" => 96.0, "pc" => 16.0)

# aesthetics of text that Makie does not have
const _text_aes = (:hjust, :vjust, :angle, :family, :fontface, :lineheight)

function compute_text(aes_dict, args_dict, required_aes, plot_data)
    # for geom_label, Makie has other names
    name(k) = args_dict[:geom_name] == "geom_label" ? Symbol(:text_, k) : k
    n = nrow(plot_data)
    given(k) = hasproperty(plot_data, k) ? Any[v isa CategoricalValue ? CategoricalArrays.unwrap(v) : v for v in plot_data[!, k]] :
               haskey(args_dict, k) ? pop!(args_dict, k) : nothing
    each(v, i) = v isa AbstractVector ? v[i] : v

    # where the text is on the axes
    function places(col)
        v = plot_data[!, col]
        v = _is_discrete(v) ? Float64.(levelcode.(v isa CategoricalArray ? v : CategoricalArray(v))) : Float64.(v)
        lo, hi = get(args_dict[:data_range], col, (0.5, maximum(v; init=0.0) + 0.5))
        return hi > lo ? (v .- lo) ./ (hi - lo) : fill(0.5, n)
    end
    px, py = places(:x), places(:y)

    hjust, vjust = given(:hjust), given(:vjust)
    if !haskey(args_dict, :align) && !hasproperty(plot_data, :align)
        h, v = something(hjust, 0.5), something(vjust, 0.5)
        plot_data[!, name(:align)] = [(justification(each(h, i), px[i]), justification(each(v, i), py[i])) for i in 1:n]
    end
    angle = given(:angle)
    isnothing(angle) || (plot_data[!, name(:rotation)] = [deg2rad(Float64(each(angle, i))) for i in 1:n])

    family, face = given(:family), given(:fontface)
    if family isa AbstractVector || face isa AbstractVector
        theme_font(f) = f isa Symbol ? Makie.to_font(Makie.to_value(Makie.theme(:fonts)), f) : Makie.to_font(f)
        plot_data.font = [theme_font(text_font(each(family, i), each(face, i))) for i in 1:n]
    elseif !isnothing(family) || !isnothing(face)
        args_dict[:font] = text_font(family, face)
    end
    height = given(:lineheight)
    isnothing(height) || (args_dict[:lineheight] = Float64(first(height)))

    unit = string(pop!(args_dict, :size_unit, "px"))
    haskey(_size_units, unit) || throw(ArgumentError("size_unit should be one of $(join(sort(collect(keys(_size_units))), ", ")), not \"$unit\""))
    if unit != "px"
        for k in (:size, :fontsize)
            haskey(args_dict, k) && (args_dict[k] = args_dict[k] .* _size_units[unit])
        end
    end

    if pop!(args_dict, :parse, false)
        plot_data.text = Makie.LaTeXString.("\$" .* string.(plot_data.text) .* "\$")
    end
    if pop!(args_dict, :check_overlap, false)
        size = get(args_dict, :size, get(args_dict, :fontsize, 14))
        plot_data = plot_data[text_without_overlap(px, py, string.(plot_data.text), size isa Real ? size : 14), :]
    end
    return (aes_dict, args_dict, required_aes, plot_data)
end

"""
Internal function. The rows of the labels that do not cover an earlier one. The size of the text is an estimate, for a plot of
500 by 400 pixels.
"""
function text_without_overlap(px, py, labels, size)
    kept = Int[]
    width(i) = 0.55 * size * maximum(length, split(labels[i], '\n'))
    height(i) = 1.2 * size * (1 + count('\n', labels[i]))
    for i in eachindex(labels)
        free = all(kept) do k
            500 * abs(px[i] - px[k]) >= (width(i) + width(k)) / 2 || 400 * abs(py[i] - py[k]) >= (height(i) + height(k)) / 2
        end
        free && push!(kept, i)
    end
    return kept
end

# issue 234
@testitem "options of text" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    df = DataFrame(x=[1, 2, 3, 3.01], y=[1, 2, 3, 3], t=["a", "b", "c", "d"], s=[1, 5, 9, 9], a=[0, 45, 90, 90], f=["plain", "bold", "italic", "bold"])
    p = ggplot(df, @aes(x, y, label = t))
    options(args...; geom=geom_text, kwargs...) = first(drawn(p + geom(args...; kwargs...))).kwargs

    align(; kwargs...) = options(; kwargs...)[:align]
    @test align() == [0.5, 0.5]
    @test align(hjust=0, vjust="top") == [0, 1]
    @test align(hjust="inward") == [[0, 0.5], [0, 0.5], [1, 0.5], [1, 0.5]]
    @test align(hjust="outward")[1] == [1, 0.5]
    @test align(align=(:left, :center)) == [0, 0.5]
    @test options(geom=geom_label, hjust="left")[:text_align] == (0, 0.5)
    @test_throws ArgumentError options(hjust="nope")

    @test options(angle=90)[:rotation] == Makie.to_rotation(pi / 2)
    @test options(@aes(angle = a))[:rotation] == Makie.to_rotation.(deg2rad.(df.a))
    @test options(geom=geom_label, angle=180)[:text_rotation] ≈ pi

    @test options(check_overlap=true)[:text] == ["a", "b", "c"]
    @test options(fontface="bold")[:font] == :bold
    @test endswith(TidierPlots.text_font("serif", "italic"), " Italic")
    @test TidierPlots.text_font("Some Font", nothing) == "Some Font"
    @test_throws ArgumentError TidierPlots.text_font(nothing, "nope")
    @test length(unique(options(@aes(fontface = f))[:font])) == 3
    @test options(size=11, size_unit="pt")[:fontsize] ≈ 44 / 3
    @test options(parse=true)[:text][1] isa Makie.LaTeXString

    # sizes have a scale
    sizes = options(@aes(size = s))[:fontsize]
    @test sizes[1] == 10 && sizes[3] == 24 && 10 < sizes[2] < 24
    @test extrema(drawn(p + geom_text(@aes(size = s)) + scale_size(range=(5, 6)))[1].kwargs[:fontsize]) == (5, 6)
    @test drawn(p + geom_text(@aes(size = s)) + scale_size_identity())[1].kwargs[:fontsize] == df.s

    for args in ((; hjust=0, angle=45, fontface="bold"), (; parse=true), (; check_overlap=true, lineheight=0.8), (; size=5, size_unit="mm"))
        @test plot_will_render(p + geom_text(; args...))
        @test plot_will_render(p + geom_label(; args...))
    end
    @test plot_will_render(p + geom_text(@aes(fontface = f, size = s, angle = a, hjust = x)))
    df.t = Any[Makie.rich("a", Makie.subscript("1")), "b", "c", "d"]
    @test plot_will_render(ggplot(df, @aes(x, y, label = t)) + geom_text())
end
