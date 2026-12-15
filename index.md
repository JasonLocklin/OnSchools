# OnSchools

OnSchools gives Ontario’s open school data as tidy, documented tables in
R:

- the provincial assessment results of the Education Quality and
  Accountability Office (EQAO), from 2021-2022: results, achievement
  levels, participation, who the students are, and what they answered in
  the questionnaires.
- the Ministry of Education’s school and board information: the list of
  schools with their addresses and programs, enrolment since 2011-2012,
  enrolment by grade, student demographics, graduation and credits, and
  licensed child care in schools.

Every table and every column has a description. The tables share one
school number and one board number, so they join with each other, with
the Ministry’s own files and with Statistics Canada’s census data. This
package is used to provide the data for the [Ontario
Schools](https://data.locklin.science/ontarioschooldata/) website.

## Install

``` r

# install.packages("pak")
pak::pak("JasonLocklin/OnSchools")
```

## Use

Download the data once (about 45 MB), then connect:

``` r

library(OnSchools)
library(dplyr)

onschools_download()
con <- onschools_connect()

onschools_tables(con)              # the tables, with their descriptions and school years
onschools_describe(con, "results") # the columns of a table
onschools_search(con, "enrolment") # tables and columns by a word

tbl(con, "results") |>
  filter(org_level == "board", assessment == "G3", subject == "reading") |>
  select(school_year, board_name, language, met_standard_percent) |>
  arrange(school_year) |>
  collect()
```

The tables are DuckDB views. dplyr verbs run in the database, and
[`collect()`](https://dplyr.tidyverse.org/reference/compute.html) brings
the result into R. The package also holds a sample of one school board,
`onschools_connect(sample = TRUE)`, which needs no download.

Read the articles before you compare:

- [`vignette("OnSchools")`](https://OnSchools.data.Locklin.science/articles/OnSchools.md):
  getting started.
- [`vignette("comparing")`](https://OnSchools.data.Locklin.science/articles/comparing.md):
  the rows that are not schools, the missing values and their reasons,
  small counts, rounding.
- [`vignette("joining")`](https://OnSchools.data.Locklin.science/articles/joining.md):
  the keys, the Ministry’s files, and the census geography of each
  school.

## A school board’s own data

School boards receive more detailed files from EQAO. The
[eqaoetl](https://github.com/JasonLocklin/eqaoetl) project builds them
into a dataset with the same keys and column names.
`onschools_connect(dir = "<the project's folder>/data/restricted")`
opens that dataset too (`data/public` for the one without student
records).

## Related packages

- [cansim](https://mountainmath.github.io/cansim/): Statistics Canada’s
  data tables.
- [cancensus](https://mountainmath.github.io/cancensus/): Census data by
  area. `school_directory` gives each school’s dissemination area,
  census tract, municipality and census division in the form that both
  packages use.

## Licence and sources

The code is under the MIT licence (`LICENSE`). The data comes from EQAO
and the Ontario Ministry of Education. It contains information licensed
under the [Open Government Licence –
Ontario](https://www.ontario.ca/page/open-government-licence-ontario).
EQAO’s assessment data is used under licence. This project is not
affiliated with or endorsed by the Province of Ontario or its agencies.

To cite the package, use `citation("OnSchools")`.

Attestation: LLMs were used in the development of this project. It is
not AI-free code.
