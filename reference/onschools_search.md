# Search the tables and columns

Finds the tables and columns whose name or description contains a text.

## Usage

``` r
onschools_search(con, text)
```

## Arguments

- con:

  A connection from
  [`onschools_connect()`](https://OnSchools.data.Locklin.science/reference/onschools_connect.md),
  or any DuckDB connection whose views in schema `main` carry their
  descriptions as comments. A school board's own dataset built by
  eqaoetl is one such connection.

- text:

  The text to look for. The search ignores case.

## Value

A tibble with one row per match: the table, the column (`NA` for a
table's own description) and the description.

## Examples

``` r
con <- onschools_connect(sample = TRUE)
#> OnSchools data release 2026-12-14 (the sample). Contains information licensed under the Open Government Licence - Ontario (https://www.ontario.ca/page/open-government-licence-ontario). The assessment data of the Education Quality and Accountability Office is used under licence.
onschools_search(con, "enrolment")
#> # A tibble: 12 × 3
#>    table              column                    description                     
#>    <chr>              <chr>                     <chr>                           
#>  1 demographics       NA                        One row per school, board or pr…
#>  2 enrolment          NA                        One row per school and school y…
#>  3 enrolment_by_grade NA                        One row per school, school year…
#>  4 school_directory   NA                        One row per school: the dataset…
#>  5 school_summary     NA                        One row per school and school y…
#>  6 demographics       source                    Where the share comes from: sch…
#>  7 demographics       base_count                Students the board's or provinc…
#>  8 enrolment          count_na_reason           Why count is NA: suppressed (fe…
#>  9 school_summary     in_enrolment              1 if the enrolment file of enro…
#> 10 school_summary     enrolment_year            The school year of enrolment: t…
#> 11 school_summary     enrolment_count           Students enrolled in enrolment_…
#> 12 school_summary     enrolment_count_na_reason Why enrolment_count is NA: supp…
DBI::dbDisconnect(con)
```
