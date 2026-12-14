# Getting started with OnSchools

OnSchools gives Ontario’s open school data as tidy tables: the
provincial assessment results of the Education Quality and
Accountability Office (EQAO) and the school and board information of the
Ministry of Education. Each table and each column carries its
description. This page shows how to get the data, find a table and read
it.

## Get the data

The full data is about 45 MB of parquet files. Download it once:

``` r

library(OnSchools)
onschools_download()
```

The files go to a folder in your user data folder, named by the date of
the release.
[`onschools_cache_path()`](https://OnSchools.data.Locklin.science/reference/onschools_cache_path.md)
gives the folder, and
[`onschools_cache()`](https://OnSchools.data.Locklin.science/reference/onschools_cache.md)
lists the releases you have. To keep the data somewhere else, set the
environment variable `ONSCHOOLS_CACHE_PATH` before you download.

A new release comes out as the sources update, and
[`onschools_connect()`](https://OnSchools.data.Locklin.science/reference/onschools_connect.md)
opens the latest you have. To read the same data every time a script
runs, name its release in both calls: `onschools_download("2026-12-13")`
and `onschools_connect(version = "2026-12-13")`.

The package also has a small sample: one school board (Waterloo Region
DSB) and the province. The examples on these pages use the sample, so
they run without a download. To use the full data, leave out
`sample = TRUE`.

``` r

library(OnSchools)
library(dplyr, warn.conflicts = FALSE)

con <- onschools_connect(sample = TRUE)
#> OnSchools data release 2026-12-14 (the sample). Contains information licensed under the Open Government Licence - Ontario (https://www.ontario.ca/page/open-government-licence-ontario). The assessment data of the Education Quality and Accountability Office is used under licence.
```

[`onschools_connect()`](https://OnSchools.data.Locklin.science/reference/onschools_connect.md)
opens a DuckDB database in memory with one view per table. It reads
nothing into R yet.

## Find a table

[`onschools_tables()`](https://OnSchools.data.Locklin.science/reference/onschools_tables.md)
lists the tables, with their descriptions and the first and last school
year each one has.

``` r

onschools_tables(con) |>
  select(table, first_school_year, last_school_year)
#> # A tibble: 19 × 3
#>    table              first_school_year last_school_year
#>    <chr>              <chr>             <chr>           
#>  1 assessment_totals  2021-2022         2025-2026       
#>  2 board_outcomes     2024-2025         2024-2025       
#>  3 boards             2021-2022         2025-2026       
#>  4 demographics       2022-2023         2024-2025       
#>  5 enrolment          2011-2012         2024-2025       
#>  6 enrolment_by_grade 2024-2025         2024-2025       
#>  7 levels             2021-2022         2025-2026       
#>  8 levels_by_group    2021-2022         2025-2026       
#>  9 participation      2021-2022         2025-2026       
#> 10 profile            2021-2022         2025-2026       
#> 11 province_summary   2021-2022         2025-2026       
#> 12 questionnaire      2021-2022         2025-2026       
#> 13 results            2021-2022         2025-2026       
#> 14 results_by_group   2021-2022         2025-2026       
#> 15 school_child_care  NA                NA              
#> 16 school_directory   NA                NA              
#> 17 school_summary     2021-2022         2025-2026       
#> 18 schools            2021-2022         2025-2026       
#> 19 shsm_programs      2025-2026         2025-2026
```

Start with these:

| Table | What it holds |
|----|----|
| `results` | How all students did on each EQAO assessment: one row per school, board or the province, school year, assessment and subject |
| `school_summary` | One row per school and school year: enrolment, the demographic shares and the headline results side by side |
| `school_directory` | One row per school: name, board, level, address, location and the French programs it offers |
| `enrolment` | The students enrolled in each school, every year since 2011-2012 |
| `demographics` | The share of students with a characteristic, such as a first language other than English |

[`onschools_describe()`](https://OnSchools.data.Locklin.science/reference/onschools_describe.md)
gives a table’s columns, with each column’s type, description and, for a
coded column, its values.

``` r

onschools_describe(con, "results") |>
  select(column, description) |>
  head(8)
#> # A tibble: 8 × 2
#>   column        description                                                     
#>   <chr>         <chr>                                                           
#> 1 school_year   School year of the file, e.g. 2024-2025.                        
#> 2 org_level     Whose figures the row holds: province, board or school. Filter …
#> 3 board_number  The board's number as the Ministry of Education writes it, B an…
#> 4 board_name    Name of the board as written by EQAO that year. `none` on the p…
#> 5 school_number The school's number as the Ministry of Education writes it, six…
#> 6 school_name   Name of the school as written by EQAO that year. `none` on boar…
#> 7 assessment    Assessment of the file: G3, G6, G9 or G10 (the Grade 10 OSSLT),…
#> 8 eligibility   Grade 10 only: whether the students were first-time or previous…
```

[`onschools_search()`](https://OnSchools.data.Locklin.science/reference/onschools_search.md)
finds tables and columns by a word in their name or description.

``` r

onschools_search(con, "french immersion")
#> # A tibble: 2 × 3
#>   table            column               description                             
#>   <chr>            <chr>                <chr>                                   
#> 1 profile          NA                   Who the students are: one row per organ…
#> 2 school_directory offers_fsl_immersion As offers_fsl_core, for French immersio…
```

## Read a table

Read a table with
[`tbl()`](https://dplyr.tidyverse.org/reference/tbl.html) and the dplyr
verbs. DuckDB does the work, and
[`collect()`](https://dplyr.tidyverse.org/reference/compute.html) brings
the result into R.

``` r

tbl(con, "results") |>
  filter(org_level == "board", assessment == "G3", subject == "reading") |>
  select(
    school_year,
    students = fully_participating_count,
    board_percent = met_standard_percent,
    province_percent = province_met_standard_percent
  ) |>
  arrange(school_year) |>
  collect()
#> # A tibble: 5 × 4
#>   school_year students board_percent province_percent
#>   <chr>          <int>         <dbl>            <dbl>
#> 1 2021-2022       3856            72               73
#> 2 2022-2023       4134            73               73
#> 3 2023-2024       4067            68               71
#> 4 2024-2025       4076            72               74
#> 5 2025-2026       3929            70               75
```

Each row gives the number of the board’s Grade 3 students with a result
in reading, and the share of them who met the provincial standard. The
province’s share in the same language is beside it.

`school_summary` puts one school’s main figures on one row:

``` r

tbl(con, "school_summary") |>
  filter(school_year == "2024-2025", !is.na(g6_mathematics_met_standard_percent)) |>
  select(school_name, enrolment_count, low_income_percent, g6_mathematics_met_standard_percent) |>
  head(5) |>
  collect()
#> # A tibble: 5 × 4
#>   school_name          enrolment_count low_income_percent g6_mathematics_met_s…¹
#>   <chr>                          <int>              <dbl>                  <dbl>
#> 1 Abraham Erb Public …             395                 15                     85
#> 2 Hillside Public Sch…             285                 25                     19
#> 3 Alpine Public School             285                 10                     59
#> 4 Avenue Road Public …             495                 15                     34
#> 5 Ayr Public School                205                  0                     20
#> # ℹ abbreviated name: ¹​g6_mathematics_met_standard_percent
```

Before you compare schools or years, read
[`vignette("comparing")`](https://OnSchools.data.Locklin.science/articles/comparing.md).
It explains the rows that are not schools, the values that EQAO and the
Ministry do not report, and the small counts.

## Close the connection

``` r

DBI::dbDisconnect(con)
```

## A school board’s own data

A school board can build its own EQAO files into a dataset with the
eqaoetl project. That dataset has the same keys and column names. Open
it with
`onschools_connect(dir = "<the project's folder>/data/restricted")`, and
the functions on this page work on it the same way.

## Credit the sources

The data contains information licensed under the [Open Government
Licence –
Ontario](https://www.ontario.ca/page/open-government-licence-ontario).
EQAO’s assessment data is used under licence. When you publish a figure
or a table made from it, name EQAO and the Ministry of Education as the
sources. `citation("OnSchools")` gives the citation of the package.
