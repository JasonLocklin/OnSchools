# Before you compare

The tables keep every value that EQAO and the Ministry of Education
publish, in the form they publish it. Some rows are not schools, some
values are missing for a stated reason, and some counts are small. Read
this page before you compare schools, boards or years.

``` r

library(OnSchools)
library(dplyr, warn.conflicts = FALSE)

con <- onschools_connect(sample = TRUE)
#> OnSchools data release 2026-12-14 (the sample). Contains information licensed under the Open Government Licence - Ontario (https://www.ontario.ca/page/open-government-licence-ontario). The assessment data of the Education Quality and Accountability Office is used under licence.
```

## A school, its board and the province are different rows

The EQAO tables (`results`, `levels`, `participation`, `profile`,
`questionnaire` and their `_by_group` tables) hold one row per
organisation. `org_level` says whose figures a row holds: `school`,
`board` or `province`. Filter on it first. If you do not, a sum or a
mean mixes schools with their board and the province.

``` r

tbl(con, "results") |>
  count(org_level, language) |>
  collect()
#> # A tibble: 4 × 3
#>   org_level language     n
#>   <chr>     <chr>    <dbl>
#> 1 province  french      65
#> 2 school    english   3311
#> 3 board     english     65
#> 4 province  english     65
```

The school and board rows also carry the board’s and the province’s
figure for the same measure (`board_met_standard_percent`,
`province_met_standard_percent`), so a comparison with them needs no
join.

## English and French are different rows

EQAO reports the English-language and French-language schools
separately, and `language` is part of each table’s key. The province has
one row in each language. Compare a school with the province row in the
school’s language. That is the row that `province_met_standard_percent`
gives.

EQAO does not publish one figure for Ontario over both languages.
`province_summary` computes it from EQAO’s counts, rounded to one
decimal. It can differ from a figure that you average from the two
province rows.

## Grade 10 has more than one row per school

The Grade 10 literacy test (the OSSLT, `assessment == "G10"`) has two
more key columns:

- `eligibility`: `first_time_eligible` (students who write the test for
  the first time) or `previously_eligible` (students who wrote it before
  and were not yet successful).
- `administration`: `fall`, `spring` or `overall`. The `overall` row
  takes each student’s best result. So the fall and spring rows do not
  add up to the overall row.

The figure that reports usually show is the first-time eligible
students, `overall`:

``` r

tbl(con, "results") |>
  filter(
    org_level == "board",
    assessment == "G10",
    eligibility == "first_time_eligible",
    administration == "overall"
  ) |>
  select(school_year, fully_participating_count, met_standard_percent) |>
  arrange(school_year) |>
  collect()
#> # A tibble: 5 × 3
#>   school_year fully_participating_count met_standard_percent
#>   <chr>                           <int>                <dbl>
#> 1 2021-2022                        3989                   85
#> 2 2022-2023                        4309                   85
#> 3 2023-2024                        4257                   85
#> 4 2024-2025                        4242                   85
#> 5 2025-2026                        4227                   85
```

For the other assessments, `eligibility` and `administration` are
`none`.

## Missing values have a reason

A value column can be empty (`NA`). In the tables of results, students
and enrolment, its partner column ends in `_na_reason` and says why. It
is `none` when the value is present. The `board_` and `province_`
columns beside a value, and most columns of `school_directory` and
`school_summary`, have no such partner. The reasons are:

| Reason | Meaning |
|----|----|
| `not_reported` | EQAO withheld the value because the group has fewer than 10 students (EQAO writes `N/R`) |
| `suppressed` | The Ministry withheld the value because the group has fewer than 10 students (`SP`) |
| `no_data` | There is no data, for example the school did not take part (EQAO writes `N/D`) |
| `below_one_percent` | The percent is under 0.5 (EQAO writes `<1%`) |
| `not_applicable` | The measure does not apply to this row |
| `not_available` | The Ministry gives no figure, for example the school has no such students |
| `not_in_source` | The source file has no such number for this row |
| `not_on_list` | The school is not on the Ministry’s list that gives this information |

``` r

tbl(con, "results") |>
  count(record_status, met_standard_percent_na_reason) |>
  collect()
#> # A tibble: 3 × 3
#>   record_status        met_standard_percent_na_reason     n
#>   <chr>                <chr>                          <dbl>
#> 1 results_provided     none                            3420
#> 2 withheld_for_privacy not_reported                      46
#> 3 did_not_participate  no_data                           40
```

`record_status` says whether a school’s record has results at all. To
count the schools with results, filter on
`record_status == "results_provided"`.

A withheld school count makes a sum over schools too low. To get a
board’s total, use the board’s own row, not the sum of its schools. The
Ministry’s enrolment has no board rows. Add the schools, and show how
many of them have no count:

``` r

tbl(con, "enrolment") |>
  summarise(
    students = sum(count, na.rm = TRUE),
    schools_without_a_count = sum(if_else(is.na(count), 1L, 0L), na.rm = TRUE),
    .by = c(board_name, school_year)
  ) |>
  arrange(school_year) |>
  collect()
#> # A tibble: 14 × 4
#>    board_name          school_year students schools_without_a_count
#>    <chr>               <chr>          <dbl>                   <dbl>
#>  1 Waterloo Region DSB 2011-2012      62929                       0
#>  2 Waterloo Region DSB 2012-2013      63117                       0
#>  3 Waterloo Region DSB 2013-2014      62737                       0
#>  4 Waterloo Region DSB 2014-2015      62480                       0
#>  5 Waterloo Region DSB 2015-2016      62338                       0
#>  6 Waterloo Region DSB 2016-2017      63077                       0
#>  7 Waterloo Region DSB 2017-2018      64004                       0
#>  8 Waterloo Region DSB 2018-2019      64925                       0
#>  9 Waterloo Region DSB 2019-2020      65460                       0
#> 10 Waterloo Region DSB 2020-2021      64575                       0
#> 11 Waterloo Region DSB 2021-2022      64855                       1
#> 12 Waterloo Region DSB 2022-2023      65395                       1
#> 13 Waterloo Region DSB 2023-2024      65530                       0
#> 14 Waterloo Region DSB 2024-2025      65090                       2
```

## Small numbers move a lot

A percent of a small group changes by many points from one year to the
next, even when nothing changed at the school. One student in a group of
12 is more than 8 points. Show the count with each percent. In
`results`, `fully_participating_count` is the number of students that
`met_standard_percent` is a percent of.

``` r

tbl(con, "results") |>
  filter(org_level == "school", assessment == "G3", subject == "reading", record_status == "results_provided") |>
  summarise(
    school_years = n(),
    under_20_students = sum(as.integer(fully_participating_count < 20), na.rm = TRUE)
  ) |>
  collect()
#> # A tibble: 1 × 2
#>   school_years under_20_students
#>          <dbl>             <dbl>
#> 1          459                18
```

## Rounding

- EQAO publishes whole percents, so the percents of a question’s
  answers, or of the levels, may not add up to 100. A percent that you
  compute from EQAO’s counts can differ from the published one by
  rounding.
- The Ministry withholds enrolment counts under 10, and rounds each
  school’s enrolment to the nearest 5 from 2018-2019. The counts of
  earlier years are not rounded.
- The Ministry rounds each school’s demographic shares at random. The
  board and province shares in `demographics` are OnSchools’s own: the
  schools’ shares weighted by their enrolment
  (`source == "derived_from_schools"`).

## School years

A school year is written `2024-2025`. EQAO names its files by the spring
year (`G9_2025` is 2024-2025), but the tables use the school year. The
tables do not all cover the same years:
[`onschools_tables()`](https://OnSchools.data.Locklin.science/reference/onschools_tables.md)
gives the first and last year of each. `school_summary` takes the latest
enrolment and demographics at or before each EQAO year, and
`enrolment_year` and `demographics_year` say which.

EQAO’s assessments returned in 2021-2022 after two years without them,
online and with a new model. EQAO set new trend lines that year, so the
data starts in 2021-2022.

## Names change, numbers do not

A school or board can change its name, and EQAO and the Ministry do not
always spell a name the same way. Join and group on `school_number` and
`board_number`, never on a name.

Not every school is in every table. `school_summary` says where a school
is found (`in_eqao_results`, `in_enrolment`). In the sample, most
schools without EQAO results teach Grades 7 and 8 only.

``` r

tbl(con, "school_summary") |>
  filter(school_year == "2024-2025") |>
  count(school_level, in_eqao_results) |>
  collect()
#> # A tibble: 4 × 3
#>   school_level in_eqao_results     n
#>   <chr>                  <int> <dbl>
#> 1 elementary                 0    14
#> 2 secondary                  1    17
#> 3 elementary                 1    92
#> 4 NA                         0     1
```

``` r

DBI::dbDisconnect(con)
```
