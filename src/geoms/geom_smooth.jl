"""
    geom_smooth(aes(...), ...)
    geom_smooth(plot::GGPlot, aes(...), ...)

Represent data as a smoothed or linear fit.

# Arguments

- `plot::GGPlot` (optional): a plot object to add this geom to
- `aes(...)`: the names of the columns in the DataFrame that will be used in the mapping
- `...`: options that are not mapped to a column (passed to Makie.Lines)

# Required Aesthetics

- `x`
- `y`

# Optional Aesthetics (see [`aes`](@ref))

- NA

# Optional Arguments

- `se`: draw a confidence band. The default is `true` for `method = "lm"`, and `false` otherwise
- `level=0.95`: the level of the confidence band
- `span=0.75`: how much of the data is used at each point when `method` is not "lm"
- `fill`: the color of the band, if it is not the color of the line
- `method`: either "smooth" (default, loess fit) or "lm" (linear fit)
- `color` / `colour`
- `linewidth`
- `alpha`
- `linestyle` / `linetype`

# Examples

```julia
xs = range(0, 2pi, length=30)
ys = sin.(xs) .+ randn(length(xs)) * 0.5
df = DataFrame(x = xs, y = ys)

ggplot(df, @aes(x = x, y = y)) + geom_smooth() + geom_point()

penguins = penguins_data();

ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm)) +
    geom_smooth(color=:red, linewidth=10, alpha=0.5)
```
"""
function geom_smooth(plot::GGPlot, args...; kwargs...)
    return plot + geom_smooth(args...; kwargs...)
end

function geom_smooth(args...; kwargs...)
    aes_dict, args_dict = extract_aes(args, kwargs)
    args_dict["geom_name"] = "geom_smooth"

    method = get(args_dict, "method", "loess")
    # a straight line has a confidence band unless it is turned off, and a curve only has one
    # if it is asked for
    se = get(args_dict, "se", method == "lm")
    stat = by_group(method == "lm" ? stat_linear : stat_loess)

    line_args = Dict{Any,Any}(k => v for (k, v) in args_dict if !(k in ("fill", "alpha")))
    haskey(args_dict, "alpha") && !se && (line_args["alpha"] = args_dict["alpha"])
    line = build_geom(copy(aes_dict), line_args, ["x", "y"], :Lines;
        post_function=stat, grouping_aes=[:color, :colour, :fill])
    se || return line

    band_args = Dict{Any,Any}(k => v for (k, v) in args_dict if !(k in ("linewidth", "linetype", "linestyle")))
    band_args["se"] = true
    get!(band_args, "alpha", 0.6)
    haskey(band_args, "fill") && (delete!(band_args, "color"); delete!(band_args, "colour"))
    # the line already has a key in the legend
    band_args["geom_name"] = "geom_smooth_band"
    band = build_geom(copy(aes_dict), band_args, ["x", "lower", "upper"], :Band;
        special_aes=haskey(band_args, "fill") ? Dict(:fill => :color, :color => :__line, :colour => :__line) : Dict(),
        post_function=stat, grouping_aes=[:color, :colour, :fill, :__line])
    return haskey(band_args, "fill") ? [band, line] : [line, band]
end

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
    R = I - L
    D = R * R'
    δ1, δ2 = tr(D), sum(abs2, D)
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

function stat_loess(
    aes_dict,
    args_dict,
    required_aes::Vector{String},
    plot_data::DataFrame
)
    x = Float64.(plot_data[!, :x])
    y = Float64.(plot_data[!, :y])
    group = first(plot_data[!, :group])
    span = Float64(get(args_dict, :span, 0.75))

    if hasproperty(plot_data, :weight)
        w = row_weights(plot_data)
        x, y, w = x[w.>0], y[w.>0], w[w.>0]
        x̂ = collect(range(extrema(x)..., length=80))
        ŷ, lower, upper = loess_fit(x, y, w ./ (sum(w) / length(w)), x̂, span, get(args_dict, :level, 0.95))
        return (aes_dict, args_dict, required_aes, DataFrame(x=x̂, y=ŷ, lower=lower, upper=upper, group=fill(group, 80)))
    end

    # the squares of values far from zero, such as dates, are not precise enough unless they are centered
    middle = sum(x) / length(x)
    model = Loess.loess(x .- middle, y; span=span, degree=2)
    se = get(args_dict, :se, false)
    points = se ? 80 : 200
    x̂ = collect(range(extrema(x)..., length=points))
    ŷ = Loess.predict(model, clamp.(x̂ .- middle, extrema(x .- middle)...))

    return_data = DataFrame(
        "x" => x̂,
        "y" => ŷ,
        "group" => fill(group, points)
    )
    if se
        return_data.lower, return_data.upper =
            loess_interval(x, y, x̂, ŷ, span, get(args_dict, :level, 0.95))
    end
    return (aes_dict, args_dict, required_aes, return_data)
end

function stat_linear(
    aes_dict,
    args_dict,
    required_aes::Vector{String},
    plot_data::DataFrame
)
    x = plot_data[!, :x]
    y = plot_data[!, :y]
    group = first(plot_data[!, :group])

    # thanks AlgebraOfGraphics
    function add_intercept_column(x::AbstractVector{T}) where {T}
        mat = similar(x, float(T), (length(x), 2))
        fill!(view(mat, :, 1), 1)
        copyto!(view(mat, :, 2), x)
        return mat
    end

    # values far from zero, such as dates, look like a second intercept unless they are centered
    middle = sum(x) / length(x)
    # the same as weighted least squares
    w = sqrt.(row_weights(plot_data))
    lin_model = GLM.lm(add_intercept_column(x .- middle) .* w, y .* w)
    x̂ = range(extrema(x)..., length=100)
    pred = DataFrame(
        GLM.predict(lin_model, add_intercept_column(x̂ .- middle); interval=:confidence, level=get(args_dict, :level, 0.95))
    )

    return_data = DataFrame(
        "x" => x̂,
        "y" => pred.prediction,
        "lower" => pred.lower,
        "upper" => pred.upper,
        "group" => repeat([group], 100)
    )

    return (aes_dict, args_dict, required_aes, return_data)
end

 @testitem "geom_smooth" setup = [TidierPlotsSetup] begin
    t = ggplot(penguins, aes(x="bill_length_mm", y="bill_depth_mm")) +
        geom_smooth() + geom_point()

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
      geom_smooth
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
              pred.upper; alpha=0.6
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
    for stat in (TidierPlots.stat_loess, TidierPlots.stat_linear)
        fit(shift) = stat(Dict(), Dict{Symbol,Any}(:se => true), ["x", "y"], DataFrame(x=x .+ shift, y=y, group=1))[4]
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
