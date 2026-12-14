# Joining with other data

The tables share two keys, the school’s number and the board’s number.
They use the form that the Ministry of Education writes, so the
Ministry’s own files join with them too. `school_directory` also places
each school in Statistics Canada’s census geography.

``` r

library(OnSchools)
library(dplyr, warn.conflicts = FALSE)

con <- onschools_connect(sample = TRUE)
#> OnSchools data release 2026-12-14 (the sample). Contains information licensed under the Open Government Licence - Ontario (https://www.ontario.ca/page/open-government-licence-ontario). The assessment data of the Education Quality and Accountability Office is used under licence.
```

## The keys

| Column          | Form                          | Example     |
|-----------------|-------------------------------|-------------|
| `school_number` | six digits, as text           | `045253`    |
| `board_number`  | `B` and five digits           | `B66176`    |
| `school_year`   | both years of the school year | `2024-2025` |

EQAO’s own files write the school number without its leading zero and
the board number without its `B`. OnSchools restores both. Keep the
numbers as text: a number type drops the leading zero.

On the board and province rows of the EQAO tables, `school_number` is
`none`. On the province rows, `board_number` is `none` too.

## Join the tables of OnSchools

Join on the keys, not on the names. This adds the city of each school
from `school_directory` to its Grade 6 results, and counts the schools
in each city:

``` r

tbl(con, "results") |>
  filter(org_level == "school", assessment == "G6", subject == "mathematics", school_year == "2024-2025") |>
  inner_join(
    tbl(con, "school_directory") |> select(school_number, city),
    by = join_by(school_number)
  ) |>
  count(city) |>
  collect()
#> # A tibble: 13 × 2
#>    city            n
#>    <chr>       <dbl>
#>  1 Waterloo       18
#>  2 Ayr             2
#>  3 Elmira          3
#>  4 Breslau         1
#>  5 Cambridge      22
#>  6 Wellesley       1
#>  7 New Dundee      1
#>  8 St Jacobs       1
#>  9 Conestogo       1
#> 10 Kitchener      37
#> 11 Baden           2
#> 12 New Hamburg     2
#> 13 Linwood         1
```

A table’s key is in its description
([`onschools_tables()`](https://OnSchools.data.Locklin.science/reference/onschools_tables.md)).
When you join two tables, check that the key is unique on the side you
look up. `school_directory` has one row per school. `enrolment` has one
row per school and school year, so join it on both.

## Join the Ministry’s files

The Ministry publishes more school data on the Ontario Data Catalogue
(<https://data.ontario.ca>). Its files have the columns “School Number”
and “Board Number”. After `janitor::clean_names()` they are
`school_number` and `board_number`, the names OnSchools uses. Read the
school number as text so it keeps its leading zero:

``` r

ministry <- readxl::read_excel("<a file from the catalogue>.xlsx", col_types = "text") |>
  janitor::clean_names()

tbl(con, "school_directory") |>
  collect() |>
  left_join(ministry, by = join_by(school_number, board_number))
```

## Join Statistics Canada’s data

`school_directory` gives each school’s 2021 census geography, from its
location:

| Column | Statistics Canada’s name | Area |
|----|----|----|
| `da_uid` | `DAUID` | the dissemination area the school is in |
| `ct_uid` | `CTUID` | the census tract, where there is one |
| `csd_uid` | `CSDUID` | the census subdivision (the municipality) |
| `cd_uid` | `CDUID` | the census division (the county or region) |
| `pr_uid` | `PRUID` | the province, `35` |
| `fsa` |  | the forward sortation area: the first three characters of the postal code |

The [cancensus](https://mountainmath.github.io/cancensus/) package gives
Census data with a `GeoUID` column in the same form. For example, the
dissemination areas of a school’s municipality (`cancensus` needs a free
API key):

``` r

areas <- cancensus::get_census(
  dataset = "CA21",
  regions = list(CSD = "3530013"),
  level = "DA",
  vectors = "v_CA21_1"
)

tbl(con, "school_directory") |>
  collect() |>
  inner_join(areas, by = join_by(da_uid == GeoUID))
```

The [cansim](https://mountainmath.github.io/cansim/) package gives
Statistics Canada’s data tables. Their `GeoUID` column joins the same
way, on `csd_uid`, `cd_uid` or `pr_uid`.

The census area around a school is not the school’s students. Students
can come from outside the area, and the Ministry’s own demographic
shares (`demographics`) describe the students.

``` r

DBI::dbDisconnect(con)
```
