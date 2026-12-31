# draws some typical plots while the package is installed, so that the first plot of a session is faster

using Logging: NullLogger, with_logger
using PrecompileTools

function typical_plots(data)
    numbers = ggplot(data, @aes(x = x, y = y))
    groups = ggplot(data, @aes(x = h, y = y))
    plots = Any[
        numbers + geom_point(),
        numbers + geom_point(@aes(color = g)) + labs(x="x", title="title", subtitle="subtitle") + theme_minimal(),
        numbers + geom_point(@aes(color = n, size = n)) + scale_color_viridis_c() + theme_bw(),
        numbers + geom_point(@aes(y = z)) + geom_smooth(method="lm") + scale_y_continuous(labels=label_percent()),
        numbers + geom_line(@aes(color = g)) + geom_smooth() + scale_color_manual(values=["red", "blue"]),
        numbers + geom_point(@aes(shape = g)) + facet_wrap(:h) + scale_x_log10(),
        numbers + geom_point(@aes(x = x / 2)) + facet_grid(rows=:g, cols=:h) + theme(legend_position="bottom"),
        numbers + geom_area(alpha=0.5) + geom_hline(yintercept=1, linetype="dashed") + geom_vline(xintercept=5),
        numbers + geom_text(@aes(label = g)) + geom_errorbar(@aes(ymin = y - 1, ymax = y + 1)) + xlim(0, 12),
        ggplot(data, @aes(x = d, y = y)) + geom_line(),
        ggplot(data, @aes(x = h, fill = g)) + geom_bar(position="dodge") + scale_fill_brewer(palette="Set1"),
        ggplot(data, @aes(x = h, fill = g)) + geom_bar() + coord_flip(),
        groups + geom_col() + theme(axis_text_x=element_text(angle=45)),
        groups + geom_boxplot(@aes(fill = g)),
        groups + geom_violin() + geom_jitter(width=0.1),
        ggplot(data, @aes(x = y)) + geom_histogram(),
        ggplot(data, @aes(x = y, fill = g)) + geom_density(alpha=0.5),
        ggplot(data, @aes(x = h, y = g, fill = n)) + geom_tile()]
    return push!(plots, plots[1] + plots[2])
end

# typical types of columns, with missing values
typical_data() = DataFrame(
    x=repeat(1.0:10.0, 4), y=[sin(i) + i / 10 for i in 1:40], n=repeat(1:8, 5),
    g=repeat(["a", "b"], 20), h=repeat(["c", "d", "e", "f"], 10),
    z=[i == 3 ? missing : i / 2 for i in 1:40], d=Date(2020) .+ Day.(1:40))

# COV_EXCL_START

@compile_workload begin
    # the package can be used if this fails, and the test below shows why it does
    try
        # some of these have warnings about missing values
        with_logger(NullLogger()) do
            for plot in typical_plots(typical_data())
                show(IOBuffer(), MIME("image/png"), draw_ggplot(plot))
            end
            mktempdir(dir -> ggsave(joinpath(dir, "plot.png"), ggplot(penguins_data(), @aes(x = species)) + geom_bar()))
        end
    catch e
        @warn "The first plots of a session will be slow, because the typical plots of TidierPlots could not be prepared." exception = e
    end
    # nothing of this is a part of new sessions
    _last_plot[] = nothing
    isdefined(Makie, :cleanup_globals) && Makie.cleanup_globals()
end

# COV_EXCL_STOP

@testitem "plots for precompilation" setup=[TidierPlotsSetup] begin
    # a new session starts without a plot. If the workload failed, there was a warning when the package was installed
    fresh = "using TidierPlots; print(try last_plot(); 1 catch; 0 end, Int(TidierPlots._current_theme[] !== nothing))"
    @test readchomp(`$(Base.julia_cmd()) --project=$(Base.active_project()) -e $fresh`) == "00"
    @test all(plot_will_render, TidierPlots.typical_plots(TidierPlots.typical_data()))
end
