# argument and aes conversions in draw

try_convert(::Type{Any}, v, ::Any, ::Any) = v

function try_convert(T::Type, v::S, arg, fname) where {S}
    v isa T && return v
    # some options accept more than one type. Use the first one that works
    types = Base.uniontypes(T)
    for t in types
        try
            # anything can be written as a Symbol, so this is only useful for text if there are other types
            t == Symbol && (length(types) == 1 || v isa AbstractString) && return Symbol(v)
            return parse(t, v)
        catch
        end
    end
    msg = "Argument '$arg' in '$fname' has value '$v' and type '$S' which cannot be " *
          "converted to the expected type '$T'."
    throw(ArgumentError(msg))
end

function convert_aes_df_types(aes_df::DataFrame, palette::Dict)
    typed_df = DataFrame[]
    for col in Symbol.(names(aes_df))
        f = haskey(palette, col) ?
            x -> convert_aes_type(palette[col](x),
            get(_makie_expected_type, string(col), Any), col) :
            x -> convert_aes_type(x,
            get(_makie_expected_type, string(col), Any), col)

        push!(typed_df, DataFrame(col => f(aes_df[!, col])))
    end
    return hcat(typed_df...)
end

function get_unique_labels(aes_df::DataFrame, palette::Dict)
    labels_df = DataFrame[]
    for col in Symbol.(names(aes_df))
        f = haskey(palette, col) ?
            x -> convert_aes_type(palette[col](x),
            get(_makie_expected_type, string(col), Any), col) :
            x -> convert_aes_type(x,
            get(_makie_expected_type, string(col), Any), col)

        push!(labels_df, DataFrame(
            col_name=string(col),
            original_value=aes_df[!, col],
            new_value=f(aes_df[!, col])
        ))
    end

    return unique(vcat(labels_df...))

end

# fallback methods - if there isn't a method defined, just do nothing

function convert_aes_type(aes_col::Any, ::Type{T}, col::Symbol) where {T}
    verbose[] && println("No conversion for $col: $(typeof(aes_col))")
    return aes_col
end

# aes_col is a Number

function convert_aes_type(aes_col::AbstractVector{T}, ::Type{Colors.RGBA}, col::Symbol) where {T<:Number}
    verbose[] && println("Converting $col to RGBA")
    return _default_continuous_palette(aes_col)
end

function convert_aes_type(aes_col::AbstractVector{T}, ::Type{Integer}, col::Symbol) where {T<:Number}
    verbose[] && println("Converting $col to Integer")
    return round.(Int, aes_col)
end

# aes_col is a String

function convert_aes_type(aes_col::AbstractVector{T}, ::Type{Colors.RGBA}, col::Symbol) where
{T<:AbstractString}
    verbose[] && println("Converting $col to RGBA")
    return _default_discrete_palette(aes_col)
end

function convert_aes_type(aes_col::AbstractVector{T}, ::Type{Integer}, col::Symbol) where
{T<:AbstractString}
    verbose[] && println("Converting $col to Integer")
    return levelcode.(CategoricalArray(aes_col))
end

# aes_col is a CategoricalArray

function convert_aes_type(aes_col::CategoricalArray, ::Type{Colors.RGBA}, col::Symbol)
    verbose[] && println("Converting $col to RGBA")
    return _default_discrete_palette(aes_col)
end

function convert_aes_type(aes_col::CategoricalArray, ::Type{Integer}, col::Symbol)
    verbose[] && println("Converting $col to Integer")
    return levelcode.(aes_col)
end

@testitem "Conversions" setup=[TidierPlotsSetup] begin
    using CategoricalArrays
    int_array = [1, 2, 3]
    num_array = [1.0, 2.0, 3.0]
    cat_array = CategoricalArray(int_array)
    color_array = TidierPlots._default_discrete_palette.(int_array)

    @test TidierPlots.try_convert(Symbol, "test", "dodge", "geom_bar") == :test
    @test_throws ArgumentError TidierPlots.try_convert(Integer, "test", "dodge", "geom_bar")

    # issue 186
    U = Union{Real,Symbol,AbstractVector{<:Real}}
    @test TidierPlots.try_convert(U, 2, "whiskerwidth", "geom_boxplot") == 2
    @test TidierPlots.try_convert(U, [1, 2], "whiskerwidth", "geom_boxplot") == [1, 2]
    @test TidierPlots.try_convert(U, "match", "whiskerwidth", "geom_boxplot") == :match
    @test_throws ArgumentError TidierPlots.try_convert(U, ["a"], "whiskerwidth", "geom_boxplot")
    @test_throws ArgumentError TidierPlots.try_convert(Real, [1, 2], "alpha", "geom_point")
    @test TidierPlots.try_convert(Function, log10, "colorscale", "geom_tile") == log10

    @test all(
        TidierPlots.convert_aes_type(num_array, Integer, :dodge) .== int_array
    )
    @test all(
        TidierPlots.convert_aes_type(int_array, Integer, :dodge) .== int_array
    )
    @test all(
        TidierPlots.convert_aes_type(cat_array, Integer, :dodge) .== int_array
    )
    @test all(
        TidierPlots.convert_aes_type(num_array, Colors.RGBA, :color) .==
        [RGB(0.267004, 0.004874, 0.329415),
            RGB(0.1281485, 0.565107, 0.5508925),
            RGB(0.993248, 0.906157, 0.143936)]
    )
    @test all(
        TidierPlots.convert_aes_type(
            ["a", "b", "c"], Colors.RGBA, :color) .==
        [RGB(0.0, 0.4470588235294118, 0.6980392156862745),
            RGB(0.9019607843137255, 0.6235294117647059, 0.0),
            RGB(0.0, 0.6196078431372549, 0.45098039215686275)]
    )
    @test all(
        TidierPlots.convert_aes_type(
            CategoricalArray(["a", "b", "c"]), Colors.RGBA, :color) .==
        [RGB(0.0, 0.4470588235294118, 0.6980392156862745),
            RGB(0.9019607843137255, 0.6235294117647059, 0.0),
            RGB(0.0, 0.6196078431372549, 0.45098039215686275)]
    )
end


# issue 186
@testitem "options with more than one type" setup=[TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
    @test plot_will_render(p + geom_density_2d(breaks=10))
    @test plot_will_render(p + geom_density_2d(breaks=[0.001, 0.005, 0.01]))
    @test plot_will_render(p + geom_point(size=(20, 5)))
    @test plot_will_render(ggplot(penguins, @aes(x = species, y = bill_length_mm)) + geom_boxplot(whiskerwidth="match"))
    @test_throws ArgumentError plot_will_render(p + geom_point(size="large"))

    df = DataFrame(x=repeat(1:4, 4), y=repeat(1:4, inner=4), z=1.0:16)
    t = ggplot(df, aes(x=:x, y=:y, z=:z))
    for colors in (:thermal, "thermal", ColorSchemes.thermal, cgrad(:thermal), [:black, :red], (:thermal, 0.5))
        @test plot_will_render(t + geom_tile(colormap=colors))
    end
    @test plot_images_equal(t + geom_tile(colormap="thermal"), t + geom_tile(colormap=ColorSchemes.thermal))
    @test plot_will_render(t + geom_tile(colorscale=log10))
end
