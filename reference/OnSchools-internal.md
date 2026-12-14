# Functions and constants for building the datasets

The building blocks of the dataset's build: the queries that make the
analysis tables from the published cells, the checks that their numbers
add up, the findings a build reports, and the descriptions of the
tables. Packages that build related datasets use them too. Analysts do
not need them.

## Usage

``` r
indicator_name(stem)

tidy_spec(
  path = system.file("spec", "tidy.yaml", package = "OnSchools", mustWork = TRUE)
)

decode_text(bytes)

parse_text(text)

NONE

NUMBER_VALUES

RESULTS_KEY

AUDIT_TABLES

TABLE_KEYS

dictionary_for(specs, columns)

WORDING_FROM

inherit_descriptions(dict, derived)

question_texts(source_dictionary)

describe_tables(con, table_docs, column_docs, schema = NULL)

finding(severity, check, where, message)

no_findings()

sql_text(x)

sql_name(x)

kv_metadata(x)

DERIVED_TABLES

derived_sql(table, names)

comment_catalog(con, dictionary, schema = NULL)

CODED_LIMIT

coded_values(con, schema, name, columns, min_rows = 0)

school_years(con, schema, name, columns)

DERIVED_TABLES

home(id, table, columns, predicate, where = "true")

numbers_matching_sql(predicate, stats = ACCOUNT_STATS)

numbers_held_sql(table, column, where)

missing_column_homes(columns_by_table)

ANALYSIS_HOMES

ANALYSIS_EXCLUSIONS

sum_checks(tables, tolerant_levels = "province")

flag(check, bad, where, message, severity = "error")

write_release(con, dir, tables, version, keys = list(), board = NULL)

check_downloads(
  root,
  manifest = system.file("manifest", "sources.yaml", package = "OnSchools", mustWork =
    TRUE),
  stop = TRUE,
  folders = NULL
)

attach_lake(con, data_dir, read_only = TRUE)

open_lake(data_dir, read_only = TRUE)

fix_school_name(name, school_number)

has_name_error(name)

locate_areas(schools, areas, id = "DAUID")

area_parents(attributes)

table_declarations(
  path = system.file("spec", "tables.yaml", package = "OnSchools", mustWork = TRUE)
)

check_declared(con, name, declaration, schema = NULL)

check_source_columns(source, header, declarations = table_declarations())

declared_docs(tables, declarations = table_declarations())

create_summary_views(con)
```

## Value

Each function returns a value for the build: SQL text, a table (a tibble
or a lazy table), a list, or `NULL` invisibly after it writes to a
database. The constants are character vectors and lists.

## Examples

``` r
sql_text("O'Neil")
#> [1] "'O''Neil'"
sql_name("school year")
#> [1] "\"school year\""
```
