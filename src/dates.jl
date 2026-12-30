# Dates are drawn as a number of days, so that every geom, statistic and position can use them.
# Date and DateTime share the unit, and can be mixed on one axis

const _Moment = Union{Date,DateTime,Time}
const _ms_per_day = 86_400_000

date_number(x::_Moment) = Dates.value(DateTime(x)) / _ms_per_day
date_number(x::Time) = Dates.value(x) / (1_000_000 * _ms_per_day)
date_number(x) = x
number_date(x::Real) = DateTime(Dates.UTM(round(Int64, x * _ms_per_day)))

function _is_date(v::AbstractVector)
    T = nonmissingtype(eltype(v))
    T !== Union{} && T <: _Moment && return true
    # geoms that move data between columns can lose the type
    return T === Any && !isempty(v) && all(x -> x isa _Moment, v)
end

const _date_positions = (
    x=[:x, :xmin, :xmax, :xend, :xintercept],
    y=[:y, :ymin, :ymax, :yend, :yintercept, :lower, :upper])

"""
Internal function. Replaces dates in the position columns by numbers. Returns the axes that show
dates, and whether all of them are whole days.
"""
function dates_to_numbers!(df::DataFrame)
    found = Dict{Symbol,Bool}()
    for (axis, cols) in pairs(_date_positions), col in intersect(cols, propertynames(df))
        _is_date(df[!, col]) || continue
        whole = all(x -> x isa Date, skipmissing(df[!, col]))
        found[axis] = get(found, axis, true) && whole
        df[!, col] = date_number.(df[!, col])
    end
    return found
end

# for geoms that combine their columns into points before the aesthetics are evaluated. Returns data in
# which the positions are numbers, and remembers which axes show dates
function dates_in_points!(aes_dict, args_dict, plot_data)
    positions = [k for k in keys(aes_dict) if k in vcat(_date_positions...)]
    evaluated = DataFrame([k => evaluate_aes(aes_dict[k], plot_data) for k in positions])
    found = dates_to_numbers!(evaluated)
    isempty(found) && return plot_data
    args_dict["date_axes"] = found
    plot_data = copy(plot_data)
    for k in positions
        name = Symbol("__", k)
        plot_data[!, name] = evaluated[!, k]
        aes_dict[k] = name => identity
    end
    return plot_data
end

"""
Internal function. Finds ticks for an axis of dates. Uses `breaks` if they are given, and about `n`
evenly spaced ticks otherwise, which are at least a day apart if `whole_days` is true.
"""
struct DateTicks
    breaks::Union{Nothing,Vector{Float64}}
    n::Int
    whole_days::Bool
    step::Union{Nothing,Period}
end

DateTicks(breaks, n, whole_days) = DateTicks(breaks, n, whole_days, nothing)

to_date_ticks(::Any, whole_days) = DateTicks(nothing, 5, whole_days)
to_date_ticks(t::Makie.WilkinsonTicks, whole_days) = DateTicks(nothing, t.k_ideal, whole_days)
to_date_ticks(t::Period, whole_days) = DateTicks(nothing, 5, whole_days, t)
to_date_ticks(t::AbstractVector, whole_days) = DateTicks(Float64.(date_number.(t)), 5, whole_days)
to_date_ticks(t::Tuple{AbstractVector,AbstractVector}, whole_days) = (date_number.(t[1]), t[2])

const _date_steps = vcat(
    [Second(i) for i in (1, 5, 15, 30)], [Minute(i) for i in (1, 5, 15, 30)],
    [Hour(i) for i in (1, 3, 6, 12)], [Day(i) for i in (1, 2, 7, 14)],
    [Month(i) for i in (1, 3, 6)], [Year(i * 10^j) for j in 0:3 for i in (1, 2, 5)])

# the first moment after `lo` that is a multiple of the step
first_tick(lo, s::Year) = (y = cld(year(ceil(lo, Year)), s.value) * s.value; DateTime(y))
first_tick(lo, s::Quarter) = first_tick(lo, Month(3 * s.value))
function first_tick(lo, s::Month)
    t = ceil(lo, Month)
    return t + Month(mod(1 - month(t), s.value))
end
first_tick(lo, ::Week) = ceil(lo, Week(1))
first_tick(lo, s) = ceil(lo, s)

function date_breaks(t::DateTicks, lo::DateTime, hi::DateTime)
    isnothing(t.step) || return collect(first_tick(lo, t.step):t.step:hi)
    span = Dates.value(hi - lo)
    steps = t.whole_days ? filter(s -> s isa Union{Day,Month,Year}, _date_steps) : _date_steps
    count(s) = span / Dates.toms(s)
    step = argmin(s -> abs(log(max(count(s), eps()) / t.n)), steps)
    return collect(first_tick(lo, step):step:hi)
end

function date_labels(dates::Vector{DateTime})
    isempty(dates) && return String[]
    midnight(d) = d == trunc(d, Day)
    # times without a day are in the year 0
    all(d -> year(d) < 1 || d == DateTime(1), dates) &&
        return Dates.format.(dates, all(d -> second(d) == 0, dates) ? "HH:MM" : "HH:MM:SS")
    all(d -> dayofyear(d) == 1 && midnight(d), dates) && return Dates.format.(dates, "yyyy")
    all(d -> day(d) == 1 && midnight(d), dates) && return Dates.format.(dates, "yyyy-mm")
    all(midnight, dates) && return Dates.format.(dates, "yyyy-mm-dd")
    # the day is only written when it changes
    time = all(d -> second(d) == 0, dates) ? "HH:MM" : "HH:MM:SS"
    return map(eachindex(dates)) do i
        new_day = i == 1 || Date(dates[i]) != Date(dates[i-1])
        Dates.format(dates[i], new_day ? time * "\nyyyy-mm-dd" : time)
    end
end

function Makie.get_ticks(t::DateTicks, scale, formatter, vmin, vmax)
    dates = isnothing(t.breaks) ? date_breaks(t, number_date(vmin), number_date(vmax)) :
            number_date.(t.breaks)
    # functions such as label_date() get the dates, and not the numbers
    labels = formatter isa Makie.Automatic ? date_labels(dates) :
             formatter isa Union{AbstractString,DateFormat} ? format_date.(dates, Ref(formatter)) :
             formatter(dates)
    return date_number.(dates), labels
end

date_limits(l) = l
date_limits(l::Union{Tuple,AbstractVector}) = Tuple(date_limits(date_number(x)) for x in l)

@testitem "dates on axes" setup=[TidierPlotsSetup] begin
    using TidierPlots: date_number, number_date, DateTicks, date_breaks, date_labels
    d = Date(2020, 1, 1)
    @test number_date(date_number(d)) == DateTime(d)
    @test number_date(date_number(DateTime(2020, 1, 1, 13, 5, 7))) == DateTime(2020, 1, 1, 13, 5, 7)
    @test date_number(Date(2020, 1, 2)) - date_number(d) == 1

    ticks(lo, hi; whole=false) = date_labels(date_breaks(DateTicks(nothing, 5, whole), DateTime(lo), DateTime(hi)))
    @test ticks(d, Date(2020, 1, 11)) == ["2020-01-01", "2020-01-03", "2020-01-05", "2020-01-07", "2020-01-09", "2020-01-11"]
    @test ticks(d, Date(2020, 6, 1)) == ["2020-01", "2020-02", "2020-03", "2020-04", "2020-05", "2020-06"]
    @test ticks(Date(2001, 3, 1), Date(2024, 6, 1)) == ["2005", "2010", "2015", "2020"]
    @test ticks(DateTime(2020, 1, 1, 20), DateTime(2020, 1, 2, 2)) ==
          ["20:00\n2020-01-01", "21:00", "22:00", "23:00", "00:00\n2020-01-02", "01:00", "02:00"]
    # a plot of days does not show hours
    @test ticks(d, Date(2020, 1, 3); whole=true) == ["2020-01-01", "2020-01-02", "2020-01-03"]

    df = DataFrame(d=repeat(d .+ Day.(0:9), 2), y=[1:10; 10:-1:1], g=repeat(["a", "b"], inner=10))
    first_axis(x) = x isa Makie.BlockSpec ? x : first_axis(x.content[1][2])
    axis(p) = first_axis(TidierPlots.as_GridLayout(p))
    shown(p; k=:xticks, f=:xtickformat) = Makie.get_ticks(axis(p).kwargs[k], identity,
        get(axis(p).kwargs, f, Makie.automatic), date_number(d), date_number(d + Day(9)))

    # issue 211
    p = ggplot(df, aes(x=:d, y=:y))
    @test first(shown(p + geom_point())[2]) == "2020-01-01"
    @test first(shown(ggplot(df, aes(x=:y, y=:d)) + geom_point(); k=:yticks, f=:ytickformat)[2]) == "2020-01-01"
    @test first(shown(p + geom_point() + scale_x_continuous(labels=label_date(format="d/m/Y")))[2]) == "1/1/2020"
    @test shown(p + geom_point() + scale_x_continuous(breaks=[d, d + Day(4)]))[2] == ["2020-01-01", "2020-01-05"]
    @test axis(p + geom_point() + lims(x=(d, d + Day(5)))).kwargs[:limits][1] == date_number.((d, d + Day(5)))
    @test shown(p + geom_point() + coord_flip(); k=:yticks, f=:ytickformat)[2][1] == "2020-01-01"

    s = DataFrame(a=[d], b=[d + Day(3)], y=[1], z=[2])
    @test axis(ggplot(s, aes(x=:a, xend=:b, y=:y, yend=:z)) + geom_segment()).kwargs[:xticks] isa DateTicks
end

@testitem "polygons and rectangles with dates" setup=[TidierPlotsSetup] begin
    d = Date(2020, 1, 1)
    df = DataFrame(a=[d, d + Day(10)], b=[d + Day(5), d + Day(20)], lo=[0, 0], hi=[1, 2], g=["u", "v"])
    rect = ggplot(df, aes(xmin=:a, xmax=:b, ymin=:lo, ymax=:hi, fill=:g)) + geom_rect()
    axis = TidierPlots.as_GridLayout(rect).content[1][2].content[1][2]
    @test axis.kwargs[:xticks] isa TidierPlots.DateTicks
    @test axis.plots[1].args[1][2][1] - axis.plots[1].args[1][1][1] == 5
    @test plot_will_render(rect + geom_vline(xintercept=d + Day(7)))
    triangle = DataFrame(x=d .+ Day.([0, 10, 5]), y=[0, 0, 1])
    @test plot_will_render(ggplot(triangle, aes(x=:x, y=:y)) + geom_polygon())
end

# issue 179, and layers that calculate something
@testitem "geoms with dates" setup=[TidierPlotsSetup] begin
    d = Date(2020, 1, 1)
    df = DataFrame(d=repeat(d .+ Day.(0:9), 2), y=[1:10; 10:-1:1], g=repeat(["a", "b"], inner=10))
    p = ggplot(df, aes(x=:d, y=:y))
    for g in (geom_line(aes(color=:g)), geom_smooth(aes(color=:g)), geom_smooth(method="lm"), geom_col(aes(fill=:g)),
        geom_histogram(aes(x=:d), binwidth=7, inherit_aes=false), geom_area(aes(fill=:g)), geom_step(aes(color=:g)))
        @test plot_will_render(p + geom_point() + g)
        @test plot_will_render(p + g + facet_wrap(:g))
    end
    @test plot_images_equal(p + geom_point() + geom_vline(xintercept=d + Day(3)),
        p + geom_point() + geom_vline(xintercept=DateTime(d + Day(3))))
end
