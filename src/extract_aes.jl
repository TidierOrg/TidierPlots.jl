# data can be any table, such as a NamedTuple of vectors
is_table(x) = x isa AbstractDataFrame || (!(x isa Union{Aesthetics,AbstractDict}) && DataFrames.Tables.istable(x))

function to_dataframe(x)
    x isa DataFrame && return x
    is_table(x) || throw(ArgumentError("Data should be a DataFrame or another table, not a $(typeof(x))"))
    return DataFrame(x; copycols=false)
end

function make_aes_extractor(required_aes)
    return function extract_aes(args, kwargs)
        aes_dict = Dict{Symbol,Pair}()
        args_dict = Dict{String,Any}()

        for arg in args
            if is_table(arg)
                args_dict["data"] = to_dataframe(arg)
            elseif arg isa Aesthetics
                if length(arg.positional) != 0
                    if length(required_aes) == 0
                        throw(ArgumentError("Positional aes detected, but meaning is ambiguous. Please use aes names in your aes call (e.g. @aes(x = x) instead of @aes(x))."))
                    end

                    length(arg.positional) > length(required_aes) && throw(ArgumentError(
                        "Too many positional aes: only $(join(required_aes, ", ")) can be given without a name."))

                    for (i, pos_arg) in enumerate(arg.positional)
                        if haskey(arg.named, Symbol(required_aes[i][1]))
                            bad_aes = required_aes[i][1]
                            throw(ArgumentError("Required aes ($bad_aes) given both positionally and by name. Choose one or the other."))
                        end
                        push!(aes_dict, Symbol(required_aes[i]) => pos_arg)
                    end
                end
                merge!(aes_dict, arg.named)
            end
        end

        d = Dict(kwargs)
        args_dict = merge(args_dict,
            Dict([String(key) => d[key] for key in keys(d)]))

        return (aes_dict, args_dict)
    end
end

extract_aes = make_aes_extractor([])
extract_plot_aes = make_aes_extractor(["x", "y"])

"""
Internal function. The values of one aesthetic, as a column with one value for each row of `data`.
"""
evaluate_aes(mapping::Pair, data::DataFrame) = select(data, first(mapping) => last(mapping) => :value).value

@testitem "extract aes" begin
    @test_throws ArgumentError TidierPlots.extract_aes([aes(:x)], Dict())

    x_extractor = TidierPlots.make_aes_extractor(["x"])

    @test_throws ArgumentError x_extractor([aes(:col1, x = :col2)], Dict())

    pos = x_extractor([aes(:col1)], Dict())
    named = x_extractor([aes(x = :col1)], Dict())

    @test pos[1][:x] == named[1][:x]
end