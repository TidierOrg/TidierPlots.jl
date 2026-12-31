# data sets for examples, which are stored as Parquet files

function read_data(name)
    # columns of Parquet2 can't be changed
    return DataFrame(Parquet2.readfile(joinpath(pkgdir(TidierPlots), "data", name * ".parq")); copycols=true)
end

"""
    penguins_data()

333 penguins from three islands in Antarctica, without the ones with missing values: `species`, `island`, `bill_length_mm`, `bill_depth_mm`, `flipper_length_mm`, `body_mass_g` and `sex`.

# Examples

```julia
ggplot(penguins_data(), @aes(bill_length_mm, bill_depth_mm, color = species)) + geom_point()
```
"""
penguins_data() = read_data("penguins")

"""
    mpg_data()

Fuel economy of 38 popular models of cars in 1999 and 2008 (234 rows): `manufacturer`, `model`, `displ` (engine displacement in litres), `year`, `cyl` (cylinders), `trans` (transmission), `drv` (`f`ront, `r`ear or `4` wheel drive), `cty` and `hwy` (miles per gallon in the city and on the highway), `fl` (type of fuel) and `class`.

# Examples

```julia
ggplot(mpg_data(), @aes(displ, hwy, color = class)) + geom_point()
```
"""
mpg_data() = read_data("mpg")

"""
    diamonds_data()

Prices and attributes of 53,940 diamonds: `carat`, `cut`, `color`, `clarity`, `depth` (total depth as a percentage), `table` (width of the top), `price` in US dollars, and `x`, `y`, `z` (length, width and depth in mm). `cut` and `clarity` are ordered from worst to best, and `color` from D (best) to J (worst).

# Examples

```julia
ggplot(diamonds_data(), @aes(cut, fill = clarity)) + geom_bar()
```
"""
function diamonds_data()
    data = read_data("diamonds")
    for (col, order) in (:cut => ["Fair", "Good", "Very Good", "Premium", "Ideal"], :color => string.('D':'J'),
        :clarity => ["I1", "SI2", "SI1", "VS2", "VS1", "VVS2", "VVS1", "IF"])
        data[!, col] = CategoricalArray(data[!, col]; levels=order, ordered=true)
    end
    return data
end

"""
    economics_data()

Economic time series of the United States, with a row for each month from 1967 to 2015: `date`, `pce` (personal consumption in billions of dollars), `pop` (population in thousands), `psavert` (savings rate), `uempmed` (median duration of unemployment in weeks) and `unemploy` (unemployed people in thousands).

# Examples

```julia
ggplot(economics_data(), @aes(date, unemploy)) + geom_line()
```
"""
economics_data() = read_data("economics")

"""
    economics_long_data()

The data of [`economics_data`](@ref) with a row for each `date` and `variable`. `value01` is the `value` between 0 (the smallest one of the variable) and 1 (the largest one).

# Examples

```julia
ggplot(economics_long_data(), @aes(date, value01, color = variable)) + geom_line()
```
"""
economics_long_data() = read_data("economics_long")

"""
    faithfuld_data()

The estimated `density` of `waiting` time (minutes between eruptions) and duration of `eruptions` of the Old Faithful geyser, on a grid of 75 by 75.

# Examples

```julia
ggplot(faithfuld_data(), @aes(waiting, eruptions, z = density)) + geom_contour()
```
"""
faithfuld_data() = read_data("faithfuld")

"""
    luv_colours_data()

The named colors of R in the LUV color space: `L`, `u`, `v`, and the name `col`.

# Examples

```julia
ggplot(luv_colours_data(), @aes(u, v)) + geom_point()
```
"""
luv_colours_data() = read_data("luv_colours")

"""
    midwest_data()

Demographic information on 437 counties of the American Midwest from the 2000 US census, such as `county`, `state`, `area`, `poptotal`, `popdensity`, `perchsd` (high school diploma), `percollege`, `percbelowpoverty` and `inmetro`.

# Examples

```julia
ggplot(midwest_data(), @aes(percollege, percbelowpoverty, color = state)) + geom_point()
```
"""
midwest_data() = read_data("midwest")

"""
    msleep_data()

Sleep of 83 mammals: `name`, `genus`, `vore` (carnivore, omnivore, ...), `order`, `conservation` status, `sleep_total`, `sleep_rem`, `sleep_cycle` and `awake` in hours, `brainwt` and `bodywt` in kilograms.

# Examples

```julia
ggplot(msleep_data(), @aes(bodywt, sleep_total)) + geom_point() + scale_x_log10()
```
"""
msleep_data() = read_data("msleep")

"""
    presidential_data()

Terms of 12 presidents of the United States from Eisenhower to Trump: `name`, `start`, `end` and `party`. `end` is a word of Julia that can't be used in `@aes`. Use `aes(xend = :end)` instead.

# Examples

```julia
ggplot(presidential_data(), aes(x = :start, xend = :end, y = :name, yend = :name, color = :party)) + geom_segment()
```
"""
presidential_data() = read_data("presidential")

"""
    seals_data()

Movement of seals, from Brillinger et al. (2004): `lat`, `long`, `delta_long` and `delta_lat`.

# Examples

```julia
ggplot(seals_data(), @aes(long, lat, xend = long + delta_long, yend = lat + delta_lat)) + geom_segment()
```
"""
seals_data() = read_data("seals")

"""
    txhousing_data()

Housing market in cities of Texas from 2000 to 2015, by month (8602 rows): `city`, `year`, `month`, `sales`, `volume` (total value of sales), `median` price, `listings`, `inventory` (months to sell all listings) and `date` (a decimal number).

# Examples

```julia
ggplot(txhousing_data(), @aes(date, median, group = city)) + geom_line(alpha = 0.2)
```
"""
txhousing_data() = read_data("txhousing")

# issue 263
@testitem "data sets" setup=[TidierPlotsSetup] begin
    sizes = Dict(penguins_data => (333, 7), mpg_data => (234, 11), diamonds_data => (53940, 10), economics_data => (574, 6), economics_long_data => (2870, 4),
        faithfuld_data => (5625, 3), luv_colours_data => (657, 4), midwest_data => (437, 28), msleep_data => (83, 11), presidential_data => (12, 4),
        seals_data => (1155, 4), txhousing_data => (8602, 9))
    for (f, s) in sizes
        @test size(f()) == s
    end
    @test levels(diamonds_data().cut)[1] == "Fair"
    @test diamonds_data().cut[1] == "Ideal"
    @test economics_data().date[1] == Date(1967, 7, 1)
    mpg = mpg_data()
    mpg.cty[1] = 3 # it can be changed
    @test plot_will_render(ggplot(mpg, @aes(displ, hwy)) + geom_point())
    @test plot_will_render(ggplot(presidential_data(), aes(x=:start, xend=:end, y=:name, yend=:name, color=:party)) + geom_segment())
    @test plot_will_render(ggplot(faithfuld_data(), @aes(waiting, eruptions, z = density)) + geom_contour())
end
