"""
    aes(args...; kwargs...)
    @aes(args...)

Describe which columns of the data are used for what.

Columns that are not named are used for the required aesthetics of the geom, in order. A calculation
is a pair of one or more columns and a function in `aes`, and an ordinary expression in `@aes`.

# Examples

```julia
aes(x = :a, y = :b)
aes(:a, :b)
aes(:a => (a -> a ./ 10), y = [:a, :b] => ((a, b) -> a .+ b))

@aes(x = a, y = b)
@aes(a / 10, y = a + b)
```
"""
function aes(args...; kwargs...)
    aes_args = Pair[arg isa Pair ? arg : Symbol(arg) => identity for arg in args]
    aes_kwargs = Dict{Symbol,Pair}()

    d = Dict(kwargs)

    for (k, v) in d
        if v isa Pair
            push!(aes_kwargs, Symbol(k) => v)
        else
            push!(aes_kwargs, Symbol(k) => Symbol(v) => identity)
        end
    end

    return Aesthetics(aes_args, aes_kwargs)
end

macro aes(exprs...)
    exprs = TidierData.parse_blocks(exprs...)
    interpolated_exprs = TidierData.parse_interpolation.(exprs)
    tidy_exprs = [i[1] for i in interpolated_exprs]

    aes_args = Pair[]
    aes_kw = Dict{Symbol,Pair}()

    for expr in tidy_exprs
        # calculations need a name to be parsed, even if they are positional
        is_call(e) = Meta.isexpr(e, :call) || (Meta.isexpr(e, :., 2) && Meta.isexpr(e.args[2], :tuple))
        positional = is_call(expr)
        named = positional ? Expr(:(=), :positional, expr) : expr
        after = Meta.isexpr(named, :(=)) && Meta.isexpr(named.args[2], :call, 2) && named.args[2].args[1] == :after_stat
        after && (named = Expr(:(=), named.args[1], named.args[2].args[2]))
        aes = TidierData.parse_tidy(named)

        if aes isa QuoteNode # positional aes with no transformations
            push!(aes_args, aes.value => identity)
            continue
        elseif aes.args[2] isa QuoteNode
            name, mapping = aes.args[3].value, aes.args[2].value => identity
        else
            tf = eval(aes)
            # the title is what was written, without the changes that make it work on columns
            name, mapping = tf[2][2], tf[1] => Labelled(tf[2][1], string(named.args[2]))
        end
        after && (mapping = after_stat(mapping))
        positional ? push!(aes_args, mapping) : push!(aes_kw, name => mapping)
    end

    return Aesthetics(aes_args, aes_kw)
end

# COV_EXCL_START

function Base.show(io::IO, aes::Aesthetics)
    println("A TidierPlots aes mapping object.")
    println("Positional:")

    for pos in aes.positional
        println(pos)
    end

    println("Named:")

    for (k, v) in aes.named
        println("$k : $v")
    end
end

# COV_EXCL_STOP

@eval const $(Symbol("@es")) = $(Symbol("@aes"))

@testitem "Aes operations" setup=[TidierPlotsSetup] begin
    t = ggplot(penguins) +
        geom_point(aes(x = :bill_length_mm => (x -> x .+ 10),
                       y = :bill_depth_mm => (y -> y .+ 20)))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm .+ 10,
                        penguins.bill_depth_mm .+ 20)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    t = ggplot(penguins) +
        geom_point(aes(x = [:bill_length_mm, :bill_depth_mm] => ((x, y) ->x .+ y), y = :bill_depth_mm))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm .+ penguins.bill_depth_mm,
                        penguins.bill_depth_mm)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    t = ggplot(penguins) +
        geom_point(aes(x = :bill_length_mm => (x -> x .- 10),
                       y = :bill_depth_mm => (y -> y .- 20)))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm .- 10,
                        penguins.bill_depth_mm .- 20)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    t = ggplot(penguins) +
        geom_point(aes(x = [:bill_length_mm, :bill_depth_mm] => ((x, y) ->x .- y), y = :bill_depth_mm))
    tm = ggplot(penguins) +
                geom_point(@aes(x = bill_length_mm - bill_depth_mm,
                                y = bill_depth_mm))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm .- penguins.bill_depth_mm,
                        penguins.bill_depth_mm)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    @test plot_images_equal(tm, m)
    t = ggplot(penguins) +
        geom_point(aes(x = :bill_length_mm => (x -> x .* 10),
                       y = :bill_depth_mm => (y -> y .* 20)))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm .* 10,
                        penguins.bill_depth_mm .* 20)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    t = ggplot(penguins) +
        geom_point(aes(x = [:bill_length_mm, :bill_depth_mm] => ((x, y) ->x .* y), y = :bill_depth_mm))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm .* penguins.bill_depth_mm,
                        penguins.bill_depth_mm)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    t = ggplot(penguins) +
        geom_point(aes(x = :bill_length_mm => (x -> x ./ 10),
                       y = :bill_depth_mm => (y -> y ./ 20)))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm ./ 10,
                        penguins.bill_depth_mm ./ 20)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    t = ggplot(penguins) +
        geom_point(aes(x = [:bill_length_mm, :bill_depth_mm] => ((x, y) ->x ./ y), y = :bill_depth_mm))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm ./ penguins.bill_depth_mm,
                        penguins.bill_depth_mm)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    my_func(x) = x ./ 10
    t = ggplot(penguins) +
        geom_point(aes(x = :bill_length_mm => my_func, y = :bill_depth_mm))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm ./ 10,
                        penguins.bill_depth_mm)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
    my_func(x, y) = x ./ y
    t = ggplot(penguins) +
        geom_point(aes(x = [:bill_length_mm, :bill_depth_mm] => my_func, y= :bill_depth_mm))
    m = Makie.plot(
        Makie.SpecApi.GridLayout(
            Makie.SpecApi.Axis(
                plots = [
                    Makie.PlotSpec(
                        :Scatter,
                        penguins.bill_length_mm ./ penguins.bill_depth_mm,
                        penguins.bill_depth_mm)
                ]
            )
        )
    )
    @test plot_images_equal(t, m)
end

@testitem "Aes specifications" setup=[TidierPlotsSetup] begin
    function Base.:(==)(aes1::TidierPlots.Aesthetics, aes2::TidierPlots.Aesthetics)
        if length(aes1.positional) != 0 || length(aes2.positional) != 0
            if length(aes2.positional) != length(aes1.positional)
                return false
            end
            if any(aes1.positional .!= aes2.positional)
                return false
            end
        end

        if length(aes1.named) != 0 || length(aes2.named) != 0
            if length(aes2.named) != length(aes1.named)
                return false
            end
            if length(intersect(keys(aes1.named), keys(aes2.named))) != length(aes1.    named)
                return false
            end
            for (k, v) in aes1.named
                if aes2.named[k] != v
                    return false
                end
            end
        end

        return true
    end

    @test aes(x = "x", y = "y") == @aes(x = x, y = y)
    @test aes(x = "x", y = "y") == @es(x = x, y = y)
    @test aes(x = "x", y = "y") == aes(x = :x, y = :y)
    @test aes("x", "y") == @aes(x, y)
    @test aes("x", "y") == @es(x, y)
    @test aes("x", "y") == aes(:x, :y)
    @test aes("x", y = "y") == aes(:x, y = :y)
    @test aes("x", y = "y") == @es(x, y = y)
    @test aes("x", y = "y") == @aes(x, y = y)
end

# issue 140
@testitem "Calculations in positional aes" setup=[TidierPlotsSetup] begin
    to_cm(x) = x ./ 10
    p = ggplot(penguins)
    named = p + geom_point(aes(x=:bill_length_mm => to_cm, y=:bill_depth_mm))
    @test plot_images_equal(named, p + geom_point(aes(:bill_length_mm => to_cm, :bill_depth_mm)))
    @test plot_images_equal(named, p + geom_point(@aes(bill_length_mm / 10, bill_depth_mm)))
    @test plot_images_equal(named, p + geom_point(@aes(bill_length_mm / 10, y = bill_depth_mm)))
    @test plot_images_equal(p + geom_point(@aes(x = sqrt.(bill_length_mm), y = bill_depth_mm)),
        p + geom_point(@aes(sqrt.(bill_length_mm), bill_depth_mm)))

    both = p + geom_point(aes(x=:bill_length_mm, y=[:bill_length_mm, :bill_depth_mm] => ((a, b) -> a .- b)))
    @test plot_images_equal(both, p + geom_point(@aes(bill_length_mm, bill_length_mm - bill_depth_mm)))
    @test plot_images_equal(both, p + geom_point(aes(:bill_length_mm, [:bill_length_mm, :bill_depth_mm] => ((a, b) -> a .- b))))
    @test !plot_images_equal(both, named)
end
