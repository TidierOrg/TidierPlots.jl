# Example data

TidierPlots has the data sets of ggplot2, and the penguins of Palmer Station. Each one is a function that returns a new `DataFrame`:

```julia
mpg = mpg_data()
```

The examples in this reference use these names for the data. Some also use three other tables:

- `mtcars`: from the package `datasets` of R ([file](https://github.com/TidierOrg/TidierPlots.jl/blob/main/docs/data/mtcars.csv))
- `faithful`: from the package `datasets` of R ([file](https://github.com/TidierOrg/TidierPlots.jl/blob/main/docs/data/faithful.csv))
- `world_sf`: `DataFrame(naturalearth("admin_0_countries", 110))` from NaturalEarth.jl, and `italy = map_data(world_sf, id = :NAME, region = "Italy")`

They start with these packages:

```julia
using TidierPlots, DataFrames, CategoricalArrays, Dates, Statistics
```

## Usage

```@docs
mpg_data
diamonds_data
economics_data
economics_long_data
faithfuld_data
luv_colours_data
midwest_data
msleep_data
penguins_data
presidential_data
seals_data
txhousing_data
```

## Examples

```@setup data
using Main.ExampleData
```

```@example data
first(mpg_data(), 5)
```

```@example data
first(diamonds_data(), 5)
```

```@example data
first(economics_data(), 5)
```

```@example data
first(msleep_data(), 5)
```

```@example data
first(txhousing_data(), 5)
```

ggplot2 reference: [diamonds](https://ggplot2.tidyverse.org/reference/diamonds.html), [economics](https://ggplot2.tidyverse.org/reference/economics.html), [faithfuld](https://ggplot2.tidyverse.org/reference/faithfuld.html), [midwest](https://ggplot2.tidyverse.org/reference/midwest.html), [mpg](https://ggplot2.tidyverse.org/reference/mpg.html), [msleep](https://ggplot2.tidyverse.org/reference/msleep.html), [presidential](https://ggplot2.tidyverse.org/reference/presidential.html), [seals](https://ggplot2.tidyverse.org/reference/seals.html), [txhousing](https://ggplot2.tidyverse.org/reference/txhousing.html), [`luv_colours`](https://ggplot2.tidyverse.org/reference/luv_colours.html)
