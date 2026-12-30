# ellipses around points, as stat_ellipse in ggplot2

covariance(X, w) = (c = vec(sum(w .* X; dims=1)) ./ sum(w); D = X .- c'; (c, D' * (w .* D) ./ (1 - sum(abs2, w ./ sum(w))) ./ sum(w)))

# the center and shape of a multivariate t distribution, as MASS::cov.trob in R
function robust_covariance(X; ν=5, tolerance=0.01, maxiter=25)
    n, p = size(X)
    w = fill(1 + p / ν, n)
    center = vec(sum(X; dims=1)) ./ n
    D = X .- center'
    for _ in 1:maxiter
        old = w
        D = X .- center'
        V = inv(Symmetric(D' * (w ./ sum(w) .* D)))
        w = (ν + p) ./ (ν .+ [dot(r, V, r) for r in eachrow(D)])
        center = vec(sum(w .* X; dims=1)) ./ sum(w)
        all(abs.(w .- old) .< tolerance) && break
    end
    return center, D' * (w .* D) ./ n
end

function compute_ellipse(d, args_dict)
    type = string(get(args_dict, :type, "t"))
    type in ("t", "norm", "euclid") || throw(ArgumentError("type should be \"t\", \"norm\" or \"euclid\", not \"$type\""))
    level, segments = get(args_dict, :level, 0.95), Int(get(args_dict, :segments, 51))
    (fx, back_x), (fy, back_y) = scale_functions(args_dict, :x), scale_functions(args_dict, :y)
    d = on_scale(on_scale(d, :x, fx), :y, fy)
    n = nrow(d)
    if n < 4
        @warn "Too few points to calculate an ellipse."
        return DataFrame()
    end
    X = Float64[d.x d.y]
    center, S = type == "t" ? robust_covariance(X) : covariance(X, row_weights(d))
    type == "euclid" && (S = [1.0 0; 0 1] .* min(S[1, 1], S[2, 2]))
    if rank(S) < 2
        @warn "An ellipse needs points that are not on a line."
        return DataFrame()
    end
    U = cholesky(Symmetric(S)).U
    radius = type == "euclid" ? level / maximum(U) : sqrt(2 * quantile(FDist(2, n - 1), level))
    angles = range(0, 2π; length=segments + 1)
    points = center' .+ radius .* ([cos.(angles) sin.(angles)] * U)
    return DataFrame(x=back_x.(points[:, 1]), y=back_y.(points[:, 2]))
end

define_stat("ellipse", Statistic(grouped(compute_ellipse), "path", [:x, :y]; options=[:type, :level, :segments]), """
    stat_ellipse(aes(...); type = "t", level = 0.95, geom = "path", ...)
    stat_ellipse(plot::GGPlot, aes(...); ...)

Draw an ellipse around the points of each group.

# Optional Arguments

- `type`: "t" (default) for a multivariate t distribution, "norm" for a multivariate normal distribution, or "euclid" for a
  circle with the radius `level`. It only looks like a circle with [`coord_fixed`](@ref)
- `level=0.95`: the share of the distribution that is inside of the ellipse
- `segments=51`: the number of segments of the line
- `geom`: "path" (default), or "polygon" for ellipses with a fill
- options of the geom

# Examples

```julia
penguins = penguins_data();
p = ggplot(penguins, @aes(x = bill_length_mm, y = bill_depth_mm, color = species)) + geom_point()

p + stat_ellipse()
p + stat_ellipse(type = "norm", linetype = "dashed")
p + stat_ellipse(@aes(fill = species), geom = "polygon", alpha = 0.2)
```
""")

# issue 226
@testitem "stat_ellipse" setup=[TidierPlotsSetup] begin
    using LinearAlgebra
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    drawn(p) = find_axis(TidierPlots.as_GridLayout(p)).plots
    X = Float64[penguins.bill_length_mm penguins.bill_depth_mm]
    n = size(X, 1)
    p = ggplot(penguins, @aes(bill_length_mm, bill_depth_mm))

    # every point of the ellipse has the same distance from the center
    line = only(drawn(p + stat_ellipse(type="norm", level=0.9)))
    c = vec(sum(X; dims=1)) ./ n
    S = (X .- c')' * (X .- c') ./ (n - 1)
    distances = [(q = [a, b] .- c; dot(q, inv(S), q)) for (a, b) in zip(line.args[1:2]...)]
    @test length(distances) == 52
    @test all(distances .≈ 2 * TidierPlots.quantile(TidierPlots.FDist(2, n - 1), 0.9))

    # the robust covariance is smaller if there are outliers, and does not change without them
    Y = [X[1:50, :]; 200 200]
    center, V = TidierPlots.robust_covariance(Y)
    @test center[1] < 45 && V[1, 1] < 100

    circle = only(drawn(p + stat_ellipse(type="euclid", level=3)))
    @test maximum(circle.args[1]) - minimum(circle.args[1]) ≈ 6 atol = 0.05
    @test length(drawn(p + stat_ellipse(@aes(color = species)))) == 3
    @test length(only(drawn(p + stat_ellipse(segments=10))).args[1]) == 11
    q = p + aes(color=:species) + geom_point() + stat_ellipse(linetype="dashed")
    @test plot_will_render(q)
    @test plot_will_render(q + stat_ellipse(aes(fill=:species), geom="polygon", alpha=0.2) + facet_wrap(:island))
    @test plot_will_render(q + scale_x_log10())
    @test_throws ArgumentError draw_ggplot(p + stat_ellipse(type="nope"))
end
