# Layers that are drawn sideways. Their aesthetics change places before anything is calculated, so
# that geoms only have to know about one direction, and what is drawn is flipped back at the end.

const _swapped_aes = Dict(:x => :y, :y => :x, :xmin => :ymin, :ymin => :xmin, :xmax => :ymax, :ymax => :xmax,
    :xend => :yend, :yend => :xend)

swap_aes(aes_dict) = Dict{Symbol,Pair}(get(_swapped_aes, k, k) => v for (k, v) in aes_dict)

function swap_arguments!(args_dict)
    for (a, b) in (("nudge_x", "nudge_y"), ("position_jitter_width", "position_jitter_height"))
        x, y = pop!(args_dict, a, nothing), pop!(args_dict, b, nothing)
        isnothing(x) || (args_dict[b] = x)
        isnothing(y) || (args_dict[a] = y)
    end
    return args_dict
end

# geoms that calculate their other axis, geoms with a category on one axis, and geoms with a range
const _one_axis_geoms = ("geom_histogram", "geom_freqpoly", "geom_density", "stat_ecdf")
const _category_geoms = ("geom_col", "geom_violin", "geom_violin_quantiles", "geom_boxplot")
const _range_geoms = ("geom_linerange", "geom_pointrange", "geom_errorbar", "geom_crossbar", "geom_crossbar_middle", "geom_ribbon")

"""
Internal function. Whether a layer is drawn along `y`: because of `orientation = "y"`, or because of the
aesthetics that it has.
"""
function is_sideways(geom_name, aes_dict, args_dict, plot_data)
    if string(get(args_dict, "orientation", nothing)) in ("x", "y")
        return string(pop!(args_dict, "orientation")) == "y"
    end
    # the direction of Makie, for categories on x
    geom_name == "geom_col" && haskey(args_dict, "direction") && return false
    given(k) = haskey(aes_dict, k) && !is_after_stat(aes_dict[k])
    stat = get(args_dict, "stat", "identity")
    kind = string(stat) == "identity" ? :none : find_stat(stat).orientation
    (geom_name in _one_axis_geoms || kind == :one) && return given(:y) && !given(:x)
    geom_name in _range_geoms && return given(:xmin) && given(:xmax) && !given(:ymin) && !given(:ymax)
    if (geom_name in _category_geoms || kind == :category) && given(:y)
        category(k) = _is_discrete(evaluate_aes(aes_dict[k], plot_data))
        return category(:y) && !(given(:x) && category(:x))
    end
    return false
end

"""
Internal function. An area between two lines, with its outline: "upper", "lower", "both", "full" or "none".
"""
function ribbon_layers(data, kwargs::Dict)
    x, lower, upper = data
    layers = LayerSpec[]
    band = Dict{Symbol,Any}(k => v for (k, v) in kwargs if k in accepted_options_by_type(:Band))
    push!(layers, LayerSpec(:Band, Any[x, lower, upper], band))
    type = string(get(kwargs, :outline_type, "both"))
    type in ("upper", "lower", "both", "full", "none") ||
        throw(ArgumentError("outline_type should be \"upper\", \"lower\", \"both\", \"full\" or \"none\", not \"$type\""))
    haskey(kwargs, :strokecolor) && type != "none" || return layers
    line = Dict{Symbol,Any}(k => v for (k, v) in kwargs if k == :linestyle)
    line[:color] = kwargs[:strokecolor]
    line[:linewidth] = get(kwargs, :linewidth, get(kwargs, :strokewidth, 1))
    lines(a, b) = Symbol(get(kwargs, :direction, :x)) == :y ? Any[b, a] : Any[a, b]
    if type == "full"
        return push!(layers, LayerSpec(:Lines, lines([x; reverse(x); x[1]], [lower; reverse(upper); lower[1]]), line))
    end
    type in ("lower", "both") && push!(layers, LayerSpec(:Lines, lines(x, lower), copy(line)))
    type in ("upper", "both") && push!(layers, LayerSpec(:Lines, lines(x, upper), copy(line)))
    return layers
end

# issue 235
@testitem "sideways layers" setup=[TidierPlotsSetup] begin
    find_axis(x) = x isa Makie.BlockSpec ? x : find_axis(x.content[1][2])
    axis(p) = find_axis(TidierPlots.as_GridLayout(p))
    drawn(p) = axis(p).plots
    df = DataFrame(g=["a", "b", "c"], m=[1.0, 2, 3], lo=[0.5, 1, 2], hi=[2.0, 3, 5])
    p = ggplot(df, @aes(y = g, x = m, xmin = lo, xmax = hi))
    upright = ggplot(df, @aes(x = g, y = m, ymin = lo, ymax = hi)) + labs(x="m", y="g")

    for geom in (geom_linerange, geom_pointrange, geom_errorbar, geom_crossbar, () -> geom_errorbar(width=0.2))
        q = p + geom()
        @test axis(q).kwargs[:yticks] == (1:3, ["a", "b", "c"])
        @test !haskey(axis(q).kwargs, :xticks)
        @test plot_images_equal(q, upright + geom() + coord_flip() + labs(x="g", y="m"))
    end
    @test only(drawn(p + geom_linerange())).kwargs[:direction] == :x

    # areas along y
    s = DataFrame(t=[3, 1, 2], v=[1.0, 2, 3], w=[2.0, 3, 5])
    band = only(drawn(ggplot(s, @aes(y = t, xmin = v, xmax = w)) + geom_ribbon()))
    @test band.kwargs[:direction] == :y
    @test band.args[1] == [3, 1, 2]
    area = ggplot(s, @aes(y = t, x = v)) + geom_area(orientation="y")
    @test only(drawn(area)).args == [[1, 2, 3], [0, 0, 0], [2, 3, 1]]
    @test plot_will_render(area)
    line = only(drawn(ggplot(s, @aes(y = t, x = v)) + geom_line(orientation="y")))
    @test line.args == [[2, 3, 1], [1, 2, 3]]

    # outlines
    r = ggplot(s, @aes(x = t, ymin = v, ymax = w))
    count_lines(q) = count(l -> l.type == :Lines, drawn(q))
    @test count_lines(r + geom_ribbon()) == 0
    @test count_lines(r + geom_ribbon(color="red")) == 2
    @test count_lines(r + geom_ribbon(color="red", outline_type="lower")) == 1
    @test count_lines(ggplot(s, @aes(t, v)) + geom_area(color="red", fill="blue")) == 1
    @test plot_will_render(r + geom_ribbon(color="red", outline_type="full", linewidth=3))
    @test_throws ArgumentError draw_ggplot(r + geom_ribbon(outline_type="nope"))
end
