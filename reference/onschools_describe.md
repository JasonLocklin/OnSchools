# Describe a table's columns

Describe a table's columns

## Usage

``` r
onschools_describe(con, table)
```

## Arguments

- con:

  A connection from
  [`onschools_connect()`](https://OnSchools.data.Locklin.science/reference/onschools_connect.md),
  or any DuckDB connection whose views in schema `main` carry their
  descriptions as comments. A school board's own dataset built by
  eqaoetl is one such connection.

- table:

  A table's name, as
  [`onschools_tables()`](https://OnSchools.data.Locklin.science/reference/onschools_tables.md)
  lists it.

## Value

A tibble with one row per column of the table: its name, type,
description and, for a coded column, its values. `values` lists them in
the order of the table's `<column>_order` where it has one, with one
list per assessment where the lists differ. It is `NA` for the other
columns and for a column with more than 60 values.

## Examples

``` r
con <- onschools_connect(sample = TRUE)
#> OnSchools data release 2026-12-14 (the sample). Contains information licensed under the Open Government Licence - Ontario (https://www.ontario.ca/page/open-government-licence-ontario). The assessment data of the Education Quality and Accountability Office is used under licence.
onschools_describe(con, "results")
#> # A tibble: 26 × 4
#>    column         type    description                                     values
#>    <chr>          <chr>   <chr>                                           <chr> 
#>  1 school_year    VARCHAR School year of the file, e.g. 2024-2025.        NA    
#>  2 org_level      VARCHAR Whose figures the row holds: province, board o… board…
#>  3 board_number   VARCHAR The board's number as the Ministry of Educatio… NA    
#>  4 board_name     VARCHAR Name of the board as written by EQAO that year… NA    
#>  5 school_number  VARCHAR The school's number as the Ministry of Educati… NA    
#>  6 school_name    VARCHAR Name of the school as written by EQAO that yea… NA    
#>  7 assessment     VARCHAR Assessment of the file: G3, G6, G9 or G10 (the… G10, …
#>  8 eligibility    VARCHAR Grade 10 only: whether the students were first… G10: …
#>  9 administration VARCHAR Grade 10 only: the fall, spring or overall adm… G10: …
#> 10 language       VARCHAR Language of the file, EQAO's Language column: … engli…
#> # ℹ 16 more rows
DBI::dbDisconnect(con)
```
