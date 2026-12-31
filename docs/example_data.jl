# what the examples of the documentation use. See docs/src/reference/data.md
module ExampleData

using Reexport
@reexport using TidierPlots, DataFrames, CategoricalArrays, Dates, Statistics
using Makie: Makie, RGBAf
using NaturalEarth, Random, RDatasets

export Makie, RGBAf
export mpg, diamonds, economics, economics_long, faithfuld, luv_colours, midwest, msleep, penguins, presidential, seals, txhousing
export mtcars, faithful, world_sf, italy

const mpg, diamonds, economics, economics_long, faithfuld, luv_colours, midwest, msleep, penguins, presidential, seals, txhousing =
    mpg_data(), diamonds_data(), economics_data(), economics_long_data(), faithfuld_data(), luv_colours_data(), midwest_data(),
    msleep_data(), penguins_data(), presidential_data(), seals_data(), txhousing_data()

const mtcars = rename(lowercase, RDatasets.dataset("datasets", "mtcars"))
const faithful = rename(lowercase, RDatasets.dataset("datasets", "faithful"))
const world_sf = DataFrame(naturalearth("admin_0_countries", 110))
const italy = map_data(world_sf, id = :NAME, region = "Italy")

Random.seed!(1)

end
