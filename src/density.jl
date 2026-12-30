# kernels with a standard deviation of 1, as in R
const _kernels = Dict{String,Function}(
    "gaussian" => u -> exp(-u^2 / 2) / sqrt(2π),
    "epanechnikov" => u -> (a = sqrt(5); abs(u) < a ? 0.75 * (1 - (u / a)^2) / a : 0.0),
    "rectangular" => u -> (a = sqrt(3); abs(u) < a ? 0.5 / a : 0.0),
    "triangular" => u -> (a = sqrt(6); abs(u) < a ? (1 - abs(u) / a) / a : 0.0),
    "biweight" => u -> (a = sqrt(7); abs(u) < a ? 15 / 16 * (1 - (u / a)^2)^2 / a : 0.0),
    "cosine" => u -> (a = 1 / sqrt(1 / 3 - 2 / π^2); abs(u) < a ? (1 + cospi(u / a)) / 2a : 0.0),
    "optcosine" => u -> (a = 1 / sqrt(1 - 8 / π^2); abs(u) < a ? π / 4 * cospi(u / 2a) / a : 0.0))

"""
Internal function. The bandwidth of a kernel density estimate: a number, or a rule of R ("nrd0" or "nrd").
"""
function density_bandwidth(x, bw="nrd0")
    bw isa Real && return bw > 0 ? Float64(bw) : throw(ArgumentError("The bandwidth should be larger than zero."))
    bw isa Function && return Float64(bw(x))
    string(bw) in ("nrd0", "nrd") ||
        throw(ArgumentError("The bandwidth should be a number, \"nrd0\" or \"nrd\", not \"$bw\""))
    length(x) < 2 && return 1.0
    s, iqr = Statistics.std(x), (quantile(x, 0.75) - quantile(x, 0.25)) / 1.34
    spread = min(s, iqr)
    spread > 0 || (spread = s > 0 ? s : abs(x[1]) > 0 ? abs(x[1]) : 1.0)
    return (string(bw) == "nrd0" ? 0.9 : 1.06) * spread * length(x)^(-0.2)
end

"""
Internal function. The kernel density of `x`, with weights `w`, at the values in `at`.
"""
function density_at(x, w, at; bw="nrd0", adjust=1, kernel="gaussian", bounds=(-Inf, Inf))
    k = get(_kernels, string(kernel)) do
        throw(ArgumentError("There is no kernel \"$kernel\". Use one of $(join(sort(collect(keys(_kernels))), ", "))"))
    end
    h = density_bandwidth(x, bw) * adjust
    w = w ./ sum(w)
    f(v) = sum(w[i] * k((v - x[i]) / h) for i in eachindex(x)) / h
    lo, hi = bounds
    return map(at) do v
        lo <= v <= hi || return 0.0
        # what is outside of the bounds is folded back
        f(v) + (isfinite(lo) ? f(2lo - v) : 0.0) + (isfinite(hi) ? f(2hi - v) : 0.0)
    end
end

const _density_options = (:adjust, :bw, :bandwidth, :kernel, :bounds, :n, :npoints, :trim)

function density_options!(args_dict)
    o = Dict{Symbol,Any}(k => pop!(args_dict, k) for k in _density_options if haskey(args_dict, k))
    n = Int(get(o, :n, get(o, :npoints, 512)))
    return n, get(o, :trim, nothing), (; bw=get(o, :bw, get(o, :bandwidth, "nrd0")), adjust=get(o, :adjust, 1),
        kernel=get(o, :kernel, "gaussian"), bounds=get(o, :bounds, (-Inf, Inf)))
end

row_weights(df) = hasproperty(df, :weight) ? Float64.(df.weight) : ones(nrow(df))

# outlines are black unless something else is chosen
function default_outline!(args_dict, plot_data)
    any(k -> haskey(args_dict, k), (:color, :colour, :strokecolor, :strokecolour)) || hasproperty(plot_data, :strokecolor) ||
        (args_dict[:strokecolor] = RGB(0, 0, 0))
    any(k -> haskey(args_dict, k), (:strokewidth, :stroke, :linewidth)) || hasproperty(plot_data, :strokewidth) ||
        hasproperty(plot_data, :linewidth) || (args_dict[:strokewidth] = 1)
    return args_dict
end

function compute_density(aes_dict, args_dict, required_aes, plot_data)
    n, trim, options = density_options!(args_dict)
    f, inverse = scale_functions(args_dict, :x)
    default_outline!(args_dict, plot_data)
    get!(args_dict, :default_fill, RGBA(0, 0, 0, 0))
    haskey(args_dict, :data_range) && haskey(args_dict[:data_range], :x) ||
        throw(ArgumentError("The density of $(eltype(plot_data.x)) can't be calculated."))
    if f !== identity
        whole = extrema(on_scale(plot_data, :x, f).x)
    else
        whole = args_dict[:data_range][:x]
    end
    out = map(collect(groupby(plot_data, :group))) do g
        d = on_scale(DataFrame(g), :x, f)
        x, w = Float64.(d.x), row_weights(d)
        lo, hi = something(trim, false) ? extrema(x) : whole
        lo = max(lo, options.bounds[1])
        hi = min(hi, options.bounds[2])
        at = collect(range(lo, hi; length=n))
        density = density_at(x, w, at; options...)
        DataFrame(x=inverse.(at), y=density, density=density, count=density .* length(x), scaled=density ./ maximum(density),
            ndensity=density ./ maximum(density), wdensity=density .* sum(w), n=length(x), group=fill(first(g.group), n))
    end
    return (aes_dict, args_dict, ["x", "lower", "upper"], reduce(vcat, out))
end

# the area below y, and its place in a stack
function place_area!(df, args_dict)
    df.lower, df.upper = zero(Float64.(df.y)), Float64.(df.y)
    if get(args_dict, "position", "identity") in ("stack", "fill")
        args = Dict{Symbol,Any}(Symbol(k) => v for (k, v) in args_dict)
        df = last(run_post_function(compute_align, Dict{Symbol,Pair}(), args, ["x", "lower", "upper"], select(df, Not(:y))))
    end
    return df
end

# issue 229
@testitem "densities" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    bands(p) = [s for s in drawn(p) if s.type == :Band]
    area(b) = sum((b.args[3][1:end-1] .+ b.args[3][2:end]) ./ 2 .* diff(b.args[1]))

    # the rule of thumb of R, and the properties of a density
    x = [1.0, 2, 4, 8, 9]
    @test TidierPlots.density_bandwidth(x) ≈ 0.9 * min(TidierPlots.Statistics.std(x), 6 / 1.34) * 5^-0.2
    grid = range(-60, 70; length=20001)
    for kernel in keys(TidierPlots._kernels)
        y = TidierPlots.density_at(x, ones(5), grid; kernel)
        @test sum(y) * step(grid) ≈ 1 atol = 1e-3
        middle = sum(y .* grid) * step(grid)
        @test middle ≈ 4.8 atol = 1e-2
        # all kernels have the same width
        h = TidierPlots.density_bandwidth(x)
        @test sum(y .* (grid .- middle) .^ 2) * step(grid) ≈ sum(abs2, x .- 4.8) / 5 + h^2 rtol = 1e-2
    end
    inside = range(0, 10; length=10001)
    @test sum(TidierPlots.density_at(x, ones(5), inside; bounds=(0, 10))) * step(inside) ≈ 1 atol = 1e-2
    @test_throws ArgumentError TidierPlots.density_at(x, ones(5), grid; kernel="nope")
    @test_throws ArgumentError TidierPlots.density_at(x, ones(5), grid; bw="nope")

    p = ggplot(penguins, @aes(body_mass_g, fill = species))
    one = ggplot(penguins, @aes(body_mass_g))
    @test length(bands(p + geom_density())) == 3
    @test 0.9 < area(only(bands(one + geom_density()))) < 1
    @test 0.9 * nrow(penguins) < area(only(bands(ggplot(penguins, @aes(body_mass_g, after_stat(count))) + geom_density()))) < nrow(penguins)
    @test maximum(only(bands(ggplot(penguins, @aes(body_mass_g, after_stat(scaled))) + geom_density())).args[3]) == 1

    # no fill, and a black outline
    b = only(bands(one + geom_density()))
    @test all(c -> Makie.to_color(c).alpha == 0, b.kwargs[:color] isa AbstractVector ? b.kwargs[:color] : [b.kwargs[:color]])
    @test any(s -> s.type == :Lines, drawn(one + geom_density()))

    # stacks
    stacked = bands(p + geom_density(position="stack"))
    @test maximum(maximum(s.args[3]) for s in stacked) > maximum(maximum(s.args[3]) for s in bands(p + geom_density()))
    @test all(≈(1), maximum(s.args[3] for s in bands(p + geom_density(position="fill"))))

    # the range of the lines
    @test length(unique(first(s.args[1]) for s in bands(p + geom_density()))) == 1
    @test length(unique(first(s.args[1]) for s in bands(p + geom_density(trim=true)))) == 3
    @test only(bands(ggplot(penguins, @aes(y = body_mass_g)) + geom_density())).kwargs[:direction] == :y
    for g in (geom_density(adjust=0.5, kernel="epanechnikov", n=100), geom_density(bw=100), geom_density(bandwidth=100, npoints=50),
        geom_density(bounds=(2700, 6300)), geom_density(direction=:y))
        @test plot_will_render(p + g)
    end
    @test plot_will_render(p + geom_density() + scale_x_log10())
    @test plot_will_render(p + geom_density(position="stack") + facet_wrap(:sex))
end
