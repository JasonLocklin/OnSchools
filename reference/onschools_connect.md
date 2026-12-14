# Connect to the data

Opens a DuckDB connection with one view per table of the data. Each
table and column carries its description as a comment. Read a table with
`dplyr::tbl(con, "results")`. The table stays out of memory until you
[`dplyr::collect()`](https://dplyr.tidyverse.org/reference/compute.html)
it.

## Usage

``` r
onschools_connect(sample = FALSE, dir = NULL, version = NULL)
```

## Arguments

- sample:

  Use the small sample that comes with the package (one school board and
  the province) in place of the downloaded data.

- dir:

  A folder of the data to open in place of the downloaded release. It
  can be a release's folder, or a school board's own dataset built by
  eqaoetl (`data/public` or `data/restricted`). The board's parquet
  files describe themselves the same way. Every parquet file of the
  folder is a view in the schema `main`. The views and macros that only
  the dataset's own database has (`schools`, `boards`, the schema
  `audit`) are not there: open `eqao.duckdb` for them.

- version:

  A release in the cache to open, as
  [`onschools_cache()`](https://OnSchools.data.Locklin.science/reference/onschools_cache.md)
  lists it, in place of the latest. A script that names its version
  reads the same data every time it runs.

## Value

A DuckDB connection. Close it with `DBI::dbDisconnect(con)`.

## Examples

``` r
con <- onschools_connect(sample = TRUE)
#> OnSchools data release 2026-12-14 (the sample). Contains information licensed under the Open Government Licence - Ontario (https://www.ontario.ca/page/open-government-licence-ontario). The assessment data of the Education Quality and Accountability Office is used under licence.
onschools_tables(con)
#> # A tibble: 19 × 4
#>    table              description             first_school_year last_school_year
#>    <chr>              <chr>                   <chr>             <chr>           
#>  1 assessment_totals  The figures of a whole… 2021-2022         2025-2026       
#>  2 board_outcomes     One row per board (or … 2024-2025         2024-2025       
#>  3 boards             One row per board and … 2021-2022         2025-2026       
#>  4 demographics       One row per school, bo… 2022-2023         2024-2025       
#>  5 enrolment          One row per school and… 2011-2012         2024-2025       
#>  6 enrolment_by_grade One row per school, sc… 2024-2025         2024-2025       
#>  7 levels             How all students did, … 2021-2022         2025-2026       
#>  8 levels_by_group    How student groups did… 2021-2022         2025-2026       
#>  9 participation      Who took part: one row… 2021-2022         2025-2026       
#> 10 profile            Who the students are: … 2021-2022         2025-2026       
#> 11 province_summary   One row per school yea… 2021-2022         2025-2026       
#> 12 questionnaire      What respondents answe… 2021-2022         2025-2026       
#> 13 results            How all students did: … 2021-2022         2025-2026       
#> 14 results_by_group   How student groups did… 2021-2022         2025-2026       
#> 15 school_child_care  One row per school and… NA                NA              
#> 16 school_directory   One row per school: th… NA                NA              
#> 17 school_summary     One row per school and… 2021-2022         2025-2026       
#> 18 schools            One row per school and… 2021-2022         2025-2026       
#> 19 shsm_programs      One row per school and… 2025-2026         2025-2026       
DBI::dbDisconnect(con)
```
