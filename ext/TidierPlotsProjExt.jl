module TidierPlotsProjExt

using TidierPlots, Proj

# the longitude or x is always first
function TidierPlots.crs_transformation(from::String, to::String)
    transformation = Proj.Transformation(from, to; always_xy=true)
    return function (p)
        # places that the projection can't show
        x, y = try
            transformation(Float64(p[1]), Float64(p[2]))
        catch e
            e isa Proj.PROJError || rethrow()
            (NaN, NaN)
        end
        return isfinite(x) && isfinite(y) ? TidierPlots.Point2d(x, y) : TidierPlots.Point2d(NaN)
    end
end

end
