using Documenter
using TidierPlots
using Proj # projections in coord_sf
import CairoMakie

TidierPlots_set("plot_show", false)
TidierPlots_set("plot_log", false)
TidierPlots_set("plot_pluto", false)
TidierPlots_set("verbose", false)

include("example_data.jl") # the data of the examples
include("pages.jl")

# names that share a docstring are described on one page, so Documenter would miss some. This finds exported names without a page
described = Set{String}()
for (root, _, files) in walkdir(joinpath(@__DIR__, "src")), file in files
    endswith(file, ".md") || continue
    for block in eachmatch(r"```@docs\n(.*?)```"s, read(joinpath(root, file), String))
        union!(described, split(replace(block[1], "TidierPlots." => "")))
    end
end
for (name, others) in TidierPlots._described_with
    string(name) in described && union!(described, string.(others))
end
# Makie exports the names of recipes, which are only used inside of the package
recipes = [:ArrowPath, :arrowpath, :arrowpath!, :DotStacks, :dotstacks, :dotstacks!]
missing_ = filter(setdiff(names(TidierPlots), recipes)) do name
    Base.binding_module(TidierPlots, name) == TidierPlots && name != :TidierPlots && !(string(name) in described)
end
isempty(missing_) || error("These exported names are not in the documentation: ", join(missing_, ", "))

makedocs(
    modules=[TidierPlots],
    sitename="TidierPlots.jl",
    authors="Randall Boyes et al.",
    format=Documenter.HTML(; size_threshold=10_000_000, collapselevel=1),
    pages=pages,
    checkdocs=:none,
    remotes=nothing
)

# names such as geom_bin_2d lose their underscores if they are not marked as code
for (root, _, files) in walkdir(joinpath(@__DIR__, "build")), file in files
    endswith(file, ".html") || continue
    text = replace(read(joinpath(root, file), String), r"<(svg|script|pre|code)\b.*?</\1>"s => " ")
    found = match(r"[^<>]{0,30}(\w<em>|</em>\w)[^<>]{0,30}", text)
    isnothing(found) || error("Underscores that are not in code on the page $(relpath(joinpath(root, file), @__DIR__)): $(found.match)")
end

deploydocs(;
    repo="github.com/TidierOrg/TidierPlots.jl",  
    branch = "gh-pages",
    devbranch = "main", 
    push_preview = true,
)
