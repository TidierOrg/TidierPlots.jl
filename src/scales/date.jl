# ---- scales for dates and times ------------------------------------------------------------

const _period_names = Dict("sec" => Second, "second" => Second, "min" => Minute, "minute" => Minute, "hour" => Hour,
    "day" => Day, "week" => Week, "month" => Month, "quarter" => Quarter, "year" => Year)

"""
Internal function. A period such as `Week(2)`, which can be written as "2 weeks".
"""
to_period(p::Period) = p
function to_period(text::AbstractString)
    m = match(r"^\s*(\d+)?\s*([a-z]+?)s?\s*$", text)
    (isnothing(m) || !haskey(_period_names, m[2])) &&
        throw(ArgumentError("\"$text\" is not a period. Use a period such as Week(2), or text such as \"2 weeks\"."))
    return _period_names[m[2]](isnothing(m[1]) ? 1 : parse(Int, m[1]))
end

# the codes that R uses in formats, with the ones of the Dates standard library
const _strftime = Dict('Y' => "yyyy", 'y' => "yy", 'm' => "mm", 'd' => "dd", 'b' => "u", 'h' => "u", 'B' => "U",
    'a' => "e", 'A' => "E", 'H' => "HH", 'M' => "MM", 'S' => "SS", 'F' => "yyyy-mm-dd", 'T' => "HH:MM:SS", 'R' => "HH:MM")

function format_date(date, format::AbstractString)
    occursin('%', format) || return Dates.format(date, format)
    return replace(format, r"%." => function (code)
        c = code[2]
        c == '%' && return "%"
        c == 'e' && return lpad(day(date), 2)
        c == 'j' && return lpad(dayofyear(date), 3, '0')
        c == 'I' && return lpad(mod1(hour(date), 12), 2, '0')
        c == 'p' && return hour(date) < 12 ? "AM" : "PM"
        c in ('W', 'V') && return lpad(week(date), 2, '0')
        haskey(_strftime, c) || throw(ArgumentError("The code %$c is not supported in the format of a date."))
        return Dates.format(date, _strftime[c])
    end)
end
format_date(date, format::DateFormat) = Dates.format(date, format)

const _date_scale_options = [:name, :breaks, :date_breaks, :n_breaks, :date_minor_breaks, :minor_breaks, :labels,
    :date_labels, :limits, :oob, :expand, :position, :guide]

function date_scale_to_ggoptions(args_dict::Dict)
    for (from, to, f) in (("date_breaks", "breaks", to_period), ("date_minor_breaks", "minor_breaks", to_period),
        ("date_labels", "labels", identity))
        haskey(args_dict, from) && (args_dict[to] = f(pop!(args_dict, from)))
    end
    return continuous_scale_to_ggoptions(args_dict)
end

"""
    scale_x_date(; name, date_breaks, date_labels, date_minor_breaks, breaks, labels, limits, ...)
    scale_x_datetime(; ...)
    scale_x_time(; ...)

An axis with dates or times. These are recognized without a scale, which is only needed to change how they are
shown. There are versions for `y`.

# Arguments

- `date_breaks`, `date_minor_breaks`: the time between two breaks: a period such as `Week(2)`, or text such as
  "2 weeks"
- `date_labels`: the format of the labels, either for the Dates standard library ("u d") or for R ("%b %d")
- `breaks`, `labels`, `limits` and the other arguments: see [`scale_x_continuous`](@ref)

# Examples

```julia
using Dates
df = DataFrame(day = Date(2024, 1, 1) .+ Day.(0:60), y = 0:60)
p = ggplot(df, @aes(x = day, y = y)) + geom_line()
p + scale_x_date(date_breaks = "2 weeks", date_labels = "%b %d")
p + scale_x_date(date_breaks = Month(1), date_minor_breaks = Week(1), date_labels = "yyyy-mm")
```
"""
scale_x_date = scale_template("x", date_scale_to_ggoptions; known=_date_scale_options)
scale_y_date = scale_template("y", date_scale_to_ggoptions; known=_date_scale_options)
scale_x_datetime = scale_x_date
scale_y_datetime = scale_y_date
scale_x_time = scale_x_date
scale_y_time = scale_y_date

for (name, scale) in (("color", :scale_color_continuous), ("colour", :scale_color_continuous),
    ("fill", :scale_fill_continuous), ("size", :scale_size), ("alpha", :scale_alpha)), type in ("date", "datetime")
    f = Symbol("scale_", name, "_", type)
    @eval begin
        function $f(args...; date_breaks=nothing, date_labels=nothing, kwargs...)
            isnothing(date_breaks) || (kwargs = (; breaks=to_period(date_breaks), kwargs...))
            isnothing(date_labels) || (kwargs = (; labels=date_labels, kwargs...))
            return $scale(args...; kwargs...)
        end
        export $f
    end
end

"""
    scale_color_date(; date_breaks, date_labels, palette, name, limits, ...)

Color scale for dates. There are also versions for `colour`, `fill`, `size` and `alpha`, and versions that end with
`datetime`. The arguments are those of [`scale_x_date`](@ref) and of the continuous scale of the aesthetic.
"""
scale_color_date

"""
Internal function. Replaces the dates in the options of a scale by numbers, for a column of dates.
"""
function date_options!(options::Dict, whole_days)
    options[:dates] = whole_days
    for k in (:limits, :breaks)
        v = get(options, k, nothing)
        v isa Union{Tuple,AbstractVector} && (options[k] = map(x -> isnothing(x) ? x : date_number(x), v))
    end
    return options
end

# issue 246
@testitem "date scales" setup=[TidierPlotsSetup] begin
    using TidierPlots: to_period, format_date, date_number
    @test to_period("2 weeks") == Week(2)
    @test to_period("month") == Month(1)
    @test to_period(Day(3)) == Day(3)
    @test_throws ArgumentError to_period("2 apples")
    @test format_date(Date(2024, 3, 5), "%b %d, %Y") == "Mar 05, 2024"
    @test format_date(Date(2024, 3, 5), "%W") == "10"
    @test format_date(DateTime(2024, 3, 5, 15), "%I %p 100%%") == "03 PM 100%"
    @test format_date(Date(2024, 3, 5), "u d") == "Mar 5"
    @test_throws ArgumentError format_date(Date(2024, 3, 5), "%Q")

    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p)).kwargs
    d = Date(2024, 1, 1)
    df = DataFrame(d=d .+ Day.(0:60), t=DateTime(2024) .+ Hour.(0:60), h=Time(6) .+ Minute.(0:10:600), y=0:60)
    p = ggplot(df, @aes(d, y)) + geom_line()
    shown(p, lo, hi) = Makie.get_ticks(axis(p)[:xticks], identity, get(axis(p), :xtickformat, Makie.automatic), date_number(lo), date_number(hi))
    s = scale_x_date("Day", date_breaks="2 weeks", date_labels="%b %d", date_minor_breaks=Week(1))
    @test shown(p + s, d, d + Day(60))[2] == ["Jan 01", "Jan 15", "Jan 29", "Feb 12", "Feb 26"]
    @test axis(p + s)[:xlabel] == "Day"
    minor = Makie.get_minor_tickvalues(axis(p + s)[:xminorticks], identity, [], date_number(d), date_number(d + Day(20)))
    @test minor == date_number.([d, d + Day(7), d + Day(14)])
    @test shown(p + scale_x_date(date_breaks=Month(1), date_labels="yyyy-mm"), d, d + Day(60))[2] == ["2024-01", "2024-02", "2024-03"]
    @test axis(p + scale_x_date(limits=(d, d + Day(9))))[:limits][1] == date_number.((d, d + Day(9)))
    for q in (p + s, ggplot(df, @aes(t, y)) + geom_line() + scale_x_datetime(date_breaks="12 hours", date_labels="%H:%M"),
        ggplot(df, @aes(y, d)) + geom_line() + scale_y_date(date_breaks="month"))
        @test plot_will_render(q)
    end

    # times of the day
    time = ggplot(df, @aes(h, y)) + geom_line()
    @test shown(time, Time(6), Time(16))[2] == ["06:00", "09:00", "12:00", "15:00"]
    @test plot_will_render(time + scale_x_time(date_breaks="2 hours"))

    # colors and sizes
    bar(p) = TidierPlots.as_GridLayout(p).content[2][2].content[1][2].kwargs
    c = ggplot(df, @aes(d, y, color = d)) + geom_point()
    @test bar(c)[:ticks][2][1] == "2024-01-06"
    @test bar(c + scale_color_date(date_breaks="1 month", date_labels="%b"))[:ticks][2] == ["Jan", "Feb", "Mar"]
    @test bar(c + scale_color_date(limits=(d, d + Day(100))))[:limits] == date_number.((d, d + Day(100)))
    @test plot_will_render(c)
    @test plot_will_render(ggplot(df, @aes(d, y, size = d)) + geom_point() + scale_size_date(date_labels="%d"))
    # a scale for categories still has one color for each day
    few = ggplot(df[1:3, :], @aes(d, y, color = d)) + geom_point() + scale_color_manual(values=["red", "blue", "green"])
    @test plot_will_render(few)
end
