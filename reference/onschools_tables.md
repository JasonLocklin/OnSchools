# The tables of the data

The tables of the data

## Usage

``` r
onschools_tables(con)
```

## Arguments

- con:

  A connection from
  [`onschools_connect()`](https://OnSchools.data.Locklin.science/reference/onschools_connect.md),
  or any DuckDB connection whose views in schema `main` carry their
  descriptions as comments. A school board's own dataset built by
  eqaoetl is one such connection.

## Value

A tibble with one row per table: its name, description, and the first
and last school year it has rows for (`NA` for a table with no
`school_year`). Line the tables up with these two years before you join
them.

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
