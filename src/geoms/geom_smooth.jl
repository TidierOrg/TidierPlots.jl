# weights of the local regression used by loess at `x0`, one for each observation
function loess_weights(x, x0, span, degree=2, prior=nothing)
    n = length(x)
    d = abs.(x .- x0)
    q = clamp(floor(Int, n * min(span, 1) + 1e-9), min(degree + 1, n), n)
    h = partialsort(d, q) * max(span, 1)
    h = h == 0 ? eps() : h
    w = map(v -> v < h ? (1 - (v / h)^3)^3 : 0.0, d)
    isnothing(prior) || (w = w .* prior)
    X = hcat((float.(x .- x0) .^ p for p in 0:degree)...)
    XW = X' .* w'
    return vec(pinv(XW * X)[1:1, :] * XW)
end

# pointwise confidence interval for a loess curve, as in R
function loess_interval(x, y, x̂, ŷ, span, level)
    n = length(x)
    L = reduce(vcat, (loess_weights(x, v, span)' for v in x))
    if n > 1000
        # the matrix products would take too long
        δ1 = δ2 = n - 2tr(L) + sum(abs2, L)
    else
        R = I - L
        D = R * R'
        δ1, δ2 = tr(D), sum(abs2, D)
    end
    σ = sqrt(sum(abs2, y .- L * y) / δ1)
    t = quantile(TDist(δ1^2 / δ2), (1 + level) / 2)
    half = [t * σ * norm(loess_weights(x, v, span)) for v in x̂]
    return ŷ .- half, ŷ .+ half
end

# a loess curve with weights, and its interval
function loess_fit(x, y, w, x̂, span, level)
    n = length(x)
    L = reduce(vcat, (loess_weights(x, v, span, 2, w)' for v in x))
    R = I - L
    # errors have a variance of σ² / w
    D = (sqrt.(w) .* R ./ w') * (R' .* sqrt.(w)')
    δ1, δ2 = tr(D), sum(abs2, D)
    σ = sqrt(sum(w .* abs2.(y .- L * y)) / δ1)
    t = quantile(TDist(δ1^2 / δ2), (1 + level) / 2)
    rows = [loess_weights(x, v, span, 2, w) for v in x̂]
    ŷ = [sum(l .* y) for l in rows]
    half = [t * σ * sqrt(sum(abs2.(l) ./ w)) for l in rows]
    return ŷ, ŷ .- half, ŷ .+ half
end

# models that geom_smooth can fit. They take the data, weights and the places of the curve, and return
# the curve and its confidence interval

# least squares, with weights, from the model matrix of the data and of the curve
function fit_least_squares(X, y, w, X̂, level)
    A = X' * (w .* X)
    V = pinv(A)
    β = V * (X' * (w .* y))
    df = length(y) - rank(A)
    ŷ = X̂ * β
    df > 0 || return ŷ, fill(NaN, length(ŷ)), fill(NaN, length(ŷ))
    σ = sqrt(sum(w .* abs2.(y .- X * β)) / df)
    half = quantile(TDist(df), (1 + level) / 2) .* σ .* [sqrt(max(dot(r, V, r), 0)) for r in eachrow(X̂)]
    return ŷ, ŷ .- half, ŷ .+ half
end

function model_matrices(formula, data, new)
    sm = GLM.StatsModels
    f = sm.apply_schema(formula, sm.schema(formula, data), GLM.LinearModel)
    y, X = sm.modelcols(f, data)
    return Float64.(y), X, sm.modelcols(f.rhs, new)
end

function fit_lm(x, y, w, x̂; level, formula=nothing)
    if isnothing(formula)
        # values far from zero, such as dates, look like a second intercept unless they are centered
        middle = sum(x) / length(x)
        line(v) = [ones(length(v)) (v .- middle)]
        return fit_least_squares(line(x), y, w, line(x̂), level)
    end
    y, X, X̂ = model_matrices(formula, DataFrame(x=x, y=y), DataFrame(x=x̂))
    return fit_least_squares(X, y, w, X̂, level)
end

const _families = Dict("binomial" => GLM.Binomial, "poisson" => GLM.Poisson, "gaussian" => GLM.Normal, "normal" => GLM.Normal,
    "gamma" => GLM.Gamma, "bernoulli" => GLM.Bernoulli)

function fit_glm(x, y, w, x̂; level, formula=nothing, family="gaussian", link=nothing)
    if !(family isa GLM.Distributions.Distribution)
        name = lowercase(string(family isa Type ? nameof(family) : family))
        haskey(_families, name) || throw(ArgumentError(
            "There is no family \"$family\". Use a distribution, or one of $(join(sort(collect(keys(_families))), ", "))"))
        family = _families[name]()
    end
    link = isnothing(link) ? GLM.canonicallink(family) : link isa Type ? link() : link
    middle = isnothing(formula) ? sum(x) / length(x) : 0.0
    formula = something(formula, GLM.@formula(y ~ x))
    y, X, X̂ = model_matrices(formula, DataFrame(x=x .- middle, y=y), DataFrame(x=x̂ .- middle))
    model = GLM.glm(X, y, family, link; wts=allequal(w) ? similar(y, 0) : w)
    η, V = X̂ * GLM.coef(model), GLM.vcov(model)
    # the interval is calculated on the scale of the link
    half = quantile(Normal(), (1 + level) / 2) .* [sqrt(max(dot(r, V, r), 0)) for r in eachrow(X̂)]
    μ(v) = GLM.linkinv.(link, v)
    lower, upper = μ(η .- half), μ(η .+ half)
    return μ(η), min.(lower, upper), max.(lower, upper)
end

# cubic B-splines with `k` functions between lo and hi, at the values in x
function spline_basis(x, lo, hi, k)
    h = (hi - lo) / (k - 3)
    B = zeros(length(x), k)
    for (r, v) in enumerate(x)
        u = (clamp(v, lo, hi) - lo) / h
        i = min(floor(Int, u), k - 4)
        t = u - i
        B[r, i+1:i+4] .= ((1 - t)^3, 3t^3 - 6t^2 + 4, -3t^3 + 3t^2 + 3t + 1, t^3) ./ 6
    end
    return B
end

second_differences(k) = [j == i ? 1.0 : j == i + 1 ? -2.0 : j == i + 2 ? 1.0 : 0.0 for i in 1:k-2, j in 1:k]

# a spline with a penalty for its curvature, which is chosen by generalized cross-validation
function fit_gam(x, y, w, x̂; level, k=10)
    lo, hi = min(minimum(x), minimum(x̂)), max(maximum(x), maximum(x̂))
    lo < hi || return fit_lm(x, y, w, x̂; level)
    n, B, D = length(x), spline_basis(x, lo, hi, k), second_differences(k)
    w = w ./ (sum(w) / n)
    A, b, P = B' * (w .* B), B' * (w .* y), D' * D
    P = P .* tr(A) ./ tr(P)
    function solve(λ)
        V = inv(Symmetric(A + λ * P + 1e-9 * tr(A) / k * I))
        β = V * b
        edf = tr(V * A)
        rss = sum(w .* abs2.(y .- B * β))
        return (; V, β, edf, rss, gcv=edf < n - 1e-6 ? n * rss / (n - edf)^2 : Inf)
    end
    best = argmin(s -> s.gcv, [solve(10.0^e) for e in -7:0.25:7])
    B̂ = spline_basis(x̂, lo, hi, k)
    ŷ, df = B̂ * best.β, n - best.edf
    σ = sqrt(best.rss / df)
    half = quantile(TDist(df), (1 + level) / 2) .* σ .* [sqrt(max(dot(r, best.V, r), 0)) for r in eachrow(B̂)]
    return ŷ, ŷ .- half, ŷ .+ half
end

function fit_loess(x, y, w, x̂; level, span=0.75, se=true)
    # the squares of values far from zero, such as dates, are not precise enough unless they are centered
    middle = sum(x) / length(x)
    x, x̂ = x .- middle, x̂ .- middle
    if !allequal(w)
        x, y, w = x[w.>0], y[w.>0], w[w.>0]
        return loess_fit(x, y, w ./ (sum(w) / length(w)), x̂, span, level)
    end
    model = Loess.loess(x, y; span=span, degree=2)
    ŷ = [lo <= v <= hi ? Loess.predict(model, v) : NaN for (lo, hi) in (extrema(x),) for v in clamp_ends(x̂, extrema(x))]
    se || return ŷ, ŷ, ŷ
    lower, upper = loess_interval(x, y, x̂, ŷ, span, level)
    return ŷ, lower, upper
end

# the first and last value can be outside of the data by a rounding error
function clamp_ends(v, (lo, hi))
    ε = 1e-9 * (hi - lo)
    return [lo - ε <= a <= lo ? lo : hi <= a <= hi + ε ? hi : a for a in v]
end

# any other function or type with `f(formula, data)` or `fit(type, formula, data)`
function fit_model(method, x, y, x̂; level, formula=nothing, args...)
    formula = something(formula, GLM.@formula(y ~ x))
    data, new = DataFrame(x=x, y=y), DataFrame(x=x̂)
    model = method isa Type ? GLM.fit(method, formula, data, values(args)...) : method(formula, data; args...)
    try
        p = DataFrame(GLM.predict(model, new; interval=:confidence, level=level))
        return Float64.(p.prediction), Float64.(p.lower), Float64.(p.upper)
    catch e
        e isa Union{MethodError,ArgumentError} || rethrow()
        ŷ = Float64.(GLM.predict(model, new))
        return ŷ, fill(NaN, length(ŷ)), fill(NaN, length(ŷ))
    end
end

const _smooth_methods = Dict{String,Function}("loess" => fit_loess, "smooth" => fit_loess, "lm" => fit_lm, "glm" => fit_glm, "gam" => fit_gam)

smooth_method(m::Union{Function,Type}) = m
smooth_method(m) = lowercase(string(m)) in ("auto", keys(_smooth_methods)...) ? lowercase(string(m)) :
                   throw(ArgumentError("There is no method \"$m\" for geom_smooth. Use one of \"auto\", $(join(repr.(sort(collect(keys(_smooth_methods)))), ", ")), or a function."))

function compute_smooth(aes_dict, args_dict, required_aes, plot_data)
    method = smooth_method(something(get(args_dict, :method, nothing), "auto"))
    groups = groupby(plot_data, :group)
    method == "auto" && (method = maximum(nrow, groups) < 1000 ? "loess" : "gam")
    take(k, default=nothing) = pop!(args_dict, k, default)
    level, se, span = Float64(get(args_dict, :level, 0.95)), get(args_dict, :se, false), Float64(get(args_dict, :span, 0.75))
    n, xseq, fullrange, formula = take(:n), take(:xseq), take(:fullrange, false), take(:formula)
    options = Dict{Symbol,Any}(pairs(something(take(:method_args), (;))))
    isnothing(formula) || (options[:formula] = formula)
    fx, back_x = scale_functions(args_dict, :x)
    fy, back_y = scale_functions(args_dict, :y)

    out = DataFrame[]
    for g in groups
        d = on_scale(on_scale(DataFrame(g), :x, fx), :y, fy)
        x, y, w = Float64.(d.x), Float64.(d.y), row_weights(d)
        if length(unique(x)) < 2
            @warn "A smooth needs more than one value of x. A group with $(nrow(d)) row$(nrow(d) == 1 ? "" : "s") is not drawn."
            continue
        end
        whole = fullrange ? Tuple(sort(collect(fx.(args_dict[:data_range][:x])))) : extrema(x)
        points = something(n, method == "loess" && !se ? 200 : 80)
        x̂ = isnothing(xseq) ? collect(range(whole...; length=points)) : Float64.(fx.(collect(xseq)))
        fitted = if method isa String
            extra = method in ("loess", "smooth") ? (; span, se) : (;)
            _smooth_methods[method](x, y, w, x̂; level, extra..., options...)
        else
            fit_model(method, x, y, x̂; level, options...)
        end
        curve = DataFrame(x=back_x.(x̂), y=back_y.(fitted[1]), lower=back_y.(fitted[2]), upper=back_y.(fitted[3]))
        curve.ymin, curve.ymax = copy(curve.lower), copy(curve.upper)
        curve.se = (fitted[3] .- fitted[2]) ./ (2 * quantile(Normal(), (1 + level) / 2))
        curve.group = fill(first(g.group), nrow(curve))
        # a loess curve ends where the data ends
        push!(out, curve[.!isnan.(curve.y), :])
    end
    isempty(out) && return (aes_dict, args_dict, required_aes, DataFrame(x=Float64[], y=Float64[], lower=Float64[], upper=Float64[], group=Any[]))
    out = reduce(vcat, out)
    "lower" in required_aes && (out = out[.!isnan.(out.lower), :])
    return (aes_dict, args_dict, required_aes, out)
end

function geom_smooth(plot::GGPlot, args...; kwargs...)
    return plot + geom_smooth(args...; kwargs...)
end

"""
    geom_smooth(aes(...), ...)
    geom_smooth(plot::GGPlot, aes(...), ...)

Show the trend of the data with a curve or a line, and a band for its confidence interval.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Lines)

# Required Aesthetics

- `x`
- `y`

# Optional Aesthetics (see [`aes`](@ref))

- `color` / `colour`, `fill`, `group`, `linetype`, `weight`

# Optional Arguments

- `method`: "loess" (a local regression, the default for fewer than 1000 points), "gam" (a spline with a penalty for its
  curvature, the default for more points), "lm" (linear), "glm", or a function that is called with a formula and a
  `DataFrame` with the columns `x` and `y`, and returns a model that `predict` can be used with
- `formula`: a formula from GLM.jl for "lm", "glm" and functions, such as `@formula(y ~ x + x^2)`
- `method_args`: a NamedTuple with other arguments, such as `(family = "binomial",)` or `(family = Poisson(), link = LogLink())` for
  "glm", or `(k = 20,)` (the number of splines) for "gam"
- `se=true`: draw a confidence band
- `level=0.95`: the level of the confidence band
- `span=0.75`: how much of the data is used at each point of a loess curve
- `fullrange=false`: continue the curve over the range of the data of all groups. This has no effect on loess curves
- `n`: the number of points of the curve
- `xseq`: the values of x at which the curve is calculated
- `orientation`: "y" to model `x` as a function of `y`
- `fill`: the color of the band, if it is not the color of the line
- `color` / `colour`, `linewidth`, `linetype`
- `alpha=0.6`: of the band

Models are fitted on the scale of the axes, so a line is straight if an axis is logarithmic.

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) + geom_point()

p + geom_smooth()
p + geom_smooth(@aes(color = species), method = "lm")
p + geom_smooth(method = "lm", formula = @formula(y ~ x + x^2), se = false)

heavy = transform(penguins, :body_mass_g => (m -> m .> 4200) => :heavy)
ggplot(heavy, @aes(x = bill_length_mm, y = heavy)) + geom_point() +
    geom_smooth(method = "glm", method_args = (family = "binomial",))
```
"""
function geom_smooth(args...; kwargs...)
    aes_dict, args_dict = extract_plot_aes(args, kwargs)
    args_dict["geom_name"] = "geom_smooth"
    smooth_method(something(get(args_dict, "method", nothing), "auto"))
    se = get!(args_dict, "se", true)

    line_args = Dict{Any,Any}(k => v for (k, v) in args_dict if !(k in ("fill", "alpha")))
    haskey(args_dict, "alpha") && !se && (line_args["alpha"] = args_dict["alpha"])
    line = build_geom(copy(aes_dict), line_args, ["x", "y"], :Lines;
        post_function=compute_smooth, grouping_aes=[:color, :colour, :fill])
    se || return line

    band_args = Dict{Any,Any}(k => v for (k, v) in args_dict if !(k in ("linewidth", "linetype", "linestyle")))
    get!(band_args, "alpha", 0.6)
    band_args["default_fill"] = RGB(0.6, 0.6, 0.6)
    haskey(band_args, "fill") && (delete!(band_args, "color"); delete!(band_args, "colour"))
    # the line already has a key in the legend
    band_args["geom_name"] = "geom_smooth_band"
    band = build_geom(copy(aes_dict), band_args, ["x", "lower", "upper"], :Band;
        special_aes=haskey(band_args, "fill") ? Dict(:fill => :color, :color => :__line, :colour => :__line) : Dict(),
        post_function=compute_smooth, grouping_aes=[:color, :colour, :fill, :__line])
    return [band, line]
end

@testitem "geom_smooth" setup = [TidierPlotsSetup] begin
    t = ggplot(penguins, aes(x="bill_length_mm", y="bill_depth_mm")) +
        geom_smooth(se=false) + geom_point()

    model = Loess.loess(penguins.bill_length_mm, penguins.bill_depth_mm; span=0.75, degree=2)
    x̂ = range(extrema(penguins.bill_length_mm)..., length=200)
    ŷ = Loess.predict(model, x̂)

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :Lines,
              x̂,
              ŷ),
            Makie.PlotSpec(
              :Scatter,
              penguins.bill_length_mm,
              penguins.bill_depth_mm
            )
          ]; xlabel="bill_length_mm", ylabel="bill_depth_mm"
        )
      )
    )

    @test plot_images_equal(t, m)

    t2 = @chain ggplot(penguins, aes(x="bill_length_mm", y="bill_depth_mm")) begin
      geom_smooth(se=false)
      geom_point
    end

    @test plot_images_equal(t, t2)

    t = ggplot(penguins, aes(x="bill_length_mm", y="bill_depth_mm")) +
        geom_smooth(method="lm") + geom_point()


    function add_intercept_column(x::AbstractVector{T}) where {T}
      mat = similar(x, float(T), (length(x), 2))
      fill!(view(mat, :, 1), 1)
      copyto!(view(mat, :, 2), x)
      return mat
    end

    lin_model = GLM.lm(add_intercept_column(penguins.bill_length_mm), penguins.bill_depth_mm)
    x̂ = range(extrema(penguins.bill_length_mm)..., length=100)
    pred = DataFrame(GLM.predict(lin_model, add_intercept_column(x̂); interval=:confidence))

    m = Makie.plot(
      Makie.SpecApi.GridLayout(
        Makie.SpecApi.Axis(
          plots=[
            Makie.PlotSpec(
              :Lines,
              x̂,
              pred.prediction),
            Makie.PlotSpec(
              :Scatter,
              penguins.bill_length_mm,
              penguins.bill_depth_mm
            ),
            Makie.PlotSpec(
              :Band,
              x̂,
              pred.lower,
              pred.upper; color=(RGB(0.6, 0.6, 0.6), 0.6)
            )
          ]; xlabel="bill_length_mm", ylabel="bill_depth_mm"
        )
      )
    )

    @test plot_images_equal(t, m)

  end

@testitem "geom_smooth bands and groups" setup = [TidierPlotsSetup] begin
    # the weights reproduce a quadratic exactly
    x = collect(1.0:20)
    w = TidierPlots.loess_weights(x, 7.3, 0.75)
    @test sum(w) ≈ 1
    @test w' * (x .^ 2) ≈ 7.3^2

    y = sin.(x) .+ x
    lo, hi = TidierPlots.loess_interval(x, y, [5.0, 10.0], [1.0, 2.0], 0.75, 0.95)
    lo80, hi80 = TidierPlots.loess_interval(x, y, [5.0, 10.0], [1.0, 2.0], 0.75, 0.8)
    @test all(lo .< lo80 .< hi80 .< hi)

    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm))
    @test length((p + geom_smooth(method="lm")).geoms) == 2
    @test length((p + geom_smooth(method="lm", se=false)).geoms) == 1
    @test length((p + geom_smooth(se=true)).geoms) == 2

    # one curve per group, in the color of the group
    layers(q) = TidierPlots.as_GridLayout(q)
    q = p + geom_smooth(@aes(color = species), method="lm", se=false)
    @test length(layers(q).content[1][2].content[1][2].plots) == 3
    for q in (geom_smooth(@aes(color = species), se=true, fill="gray"), geom_smooth(se=true, span=0.4, level=0.8))
        @test plot_will_render(p + q)
    end
end


@testitem "smooths far from zero" setup = [TidierPlotsSetup] begin
    # the fit does not depend on where x starts, as for dates
    x = collect(0.0:9)
    y = [3.0, 1, 4, 1, 5, 9, 2, 6, 5, 3]
    for method in ("loess", "lm", "gam", "glm")
        fit(shift) = TidierPlots.compute_smooth(Dict(), Dict{Symbol,Any}(:se => true, :method => method), ["x", "y"], DataFrame(x=x .+ shift, y=y, group=1))[4]
        for col in (:y, :lower, :upper)
            @test fit(0)[!, col] ≈ fit(737425)[!, col] rtol = 1e-6
        end
    end
end

@testitem "bands with a fixed fill" setup = [TidierPlotsSetup] begin
    p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) +
        geom_smooth(method="lm", fill="gray")
    axis = TidierPlots.as_GridLayout(p).content[1][2].content[1][2]
    @test count(s -> s.type == :Band, axis.plots) == 3
end

# issue 233
@testitem "methods of geom_smooth" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    curve(p) = first(s for s in drawn(p) if s.type == :Lines).args
    band(p) = first(s for s in drawn(p) if s.type == :Band).args
    p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm))
    x, y = penguins.bill_length_mm, penguins.bill_depth_mm

    @test_throws ArgumentError geom_smooth(method="banana")
    @test length((p + geom_smooth()).geoms) == 2

    # formulas
    f = GLM.@formula(y ~ x + x^2)
    model = GLM.lm(f, DataFrame(x=x, y=y))
    q = p + geom_smooth(method="lm", formula=f)
    @test curve(q)[2] ≈ GLM.predict(model, DataFrame(x=curve(q)[1]))
    reference = DataFrame(GLM.predict(model, DataFrame(x=band(q)[1]); interval=:confidence))
    @test band(q)[2] ≈ reference.lower
    @test band(q)[3] ≈ reference.upper
    @test curve(p + geom_smooth(method=GLM.lm, formula=f))[2] ≈ curve(q)[2]
    @test curve(p + geom_smooth(method=GLM.LinearModel))[2] ≈ curve(p + geom_smooth(method="lm"))[2]

    # glm
    df = DataFrame(x=x, y=penguins.body_mass_g .> 4200)
    logistic = curve(ggplot(df, @aes(x, y)) + geom_smooth(method="glm", method_args=(family="binomial",)))
    model = GLM.glm(GLM.@formula(y ~ x), DataFrame(x=x, y=Float64.(df.y)), GLM.Binomial(), GLM.LogitLink())
    @test logistic[2] ≈ GLM.predict(model, DataFrame(x=logistic[1]))
    @test all(0 .< band(ggplot(df, @aes(x, y)) + geom_smooth(method="glm", method_args=(family=GLM.Binomial(),)))[3] .< 1)
    @test_throws ArgumentError drawn(p + geom_smooth(method="glm", method_args=(family="nope",)))

    # a spline finds a curve, and a straight line stays one
    s = DataFrame(x=0:0.01:6)
    s.y = sin.(s.x) .+ 0.1 .* sin.(1000 .* s.x)
    wave = curve(ggplot(s, @aes(x, y)) + geom_smooth(method="gam"))
    @test wave[2] ≈ sin.(wave[1]) atol = 0.3
    @test TidierPlots.fit_gam([1.0, 2, 3, 4, 5], [2.0, 4, 6, 8, 10], ones(5), [1.5, 3]; level=0.95)[1] ≈ [3, 6] atol = 1e-3
    @test sum(TidierPlots.spline_basis([0.3, 1.0, 2.0], 0, 2, 8); dims=2) ≈ ones(3)

    # the range of the curve
    lines(g) = [l.args[1] for l in drawn(p + g) if l.type == :Lines]
    @test length(unique(first.(lines(geom_smooth(@aes(color = species), method="lm"))))) > 1
    @test length(unique(first.(lines(geom_smooth(@aes(color = species), method="lm", fullrange=true))))) == 1
    @test only(lines(geom_smooth(method="lm", xseq=[40, 50]))) == [40, 50]
    @test length(only(lines(geom_smooth(n=11)))) == 11
    @test plot_images_equal(p + geom_smooth(method="lm", orientation="y"),
        ggplot(penguins, @aes(bill_depth_mm, bill_length_mm)) + geom_smooth(method="lm") + coord_flip())

    # a power law is a line on logarithmic scales
    power = DataFrame(x=1.0:20, y=3 .* (1.0:20) .^ 2 .* (1 .+ 0.01 .* (-1) .^ (1:20)))
    l = curve(ggplot(power, @aes(x, y)) + geom_smooth(method="lm") + scale_x_log10() + scale_y_log10())
    @test l[2] ≈ 3 .* l[1] .^ 2 rtol = 0.02
    wide = DataFrame(x=1:10, y=[1.0, 100, 1, 200, 2, 500, 1, 3, 1, 900])
    @test plot_will_render(ggplot(wide, @aes(x, y)) + geom_smooth(method="lm") + scale_y_log10())
    @test_logs (:warn, r"more than one value") match_mode = :any drawn(ggplot(DataFrame(x=[1, 1, 2, 3], y=1:4, g=["a", "a", "b", "b"]), @aes(x, y, color = g)) + geom_smooth(method="lm"))
end

@testitem "smooth quantiles" setup=[TidierPlotsSetup] begin
    # half of the points are below the median
    x = collect(0:0.02:6)
    y = 3 .* sin.(x) .+ sin.(1000 .* x)
    for q in (0.2, 0.5, 0.8)
        fitted = TidierPlots.quantile_spline(x, y, q, ones(length(x)), x; lambda=1)
        @test sum(y .< fitted) / length(x) ≈ q atol = 0.05
        @test maximum(abs, fitted .- 3 .* sin.(x)) < 1.5
    end
    p = ggplot(DataFrame(x=x, y=y), @aes(x, y))
    @test plot_will_render(p + geom_quantile(method="rqss", lambda=0.1))
    @test !plot_images_equal(p + geom_quantile(method="rqss"), p + geom_quantile())
    @test_throws ArgumentError draw_ggplot(p + geom_quantile(method="nope"))
end
