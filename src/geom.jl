function build_geom(
    aes_dict,
    args_dict,
    required_aes,
    spec_api_function;
    pre_function=do_nothing,
    post_function=do_nothing,
    special_aes=Dict(),
    grouping_aes=Symbol[])

    plot_data = haskey(args_dict, "data") ? to_dataframe(args_dict["data"]) : nothing

    # return a geom object
    return Geom(
        aes_dict,
        args_dict,
        required_aes,
        special_aes,
        plot_data,
        spec_api_function,
        AxisOptions(Dict(), Dict(), Dict()),
        pre_function,
        post_function,
        grouping_aes
    )
end
