# SQL quoting, the tables made by a query (DERIVED_TABLES), the descriptions written as DuckDB comments (comment_catalog()), and
# what a table holds: the values of its coded columns and its school years. Needs NUMBER_VALUES (R/tables.R).

#' @rdname OnSchools-internal
#' @export
# A value as a quoted SQL string, and a name as a quoted SQL identifier.
sql_text <- \(x) ifelse(is.na(x), "null", str_c("'", str_replace_all(x, "'", "''"), "'"))
#' @rdname OnSchools-internal
#' @export
sql_name <- \(x) str_c('"', str_replace_all(x, '"', '""'), '"')
#' @rdname OnSchools-internal
#' @export
# A named vector as the struct literal of a parquet file's kv_metadata, with a missing value written empty.
kv_metadata <- \(x) str_c("{", str_c(sql_text(names(x)), ": ", sql_text(coalesce(x, "")), collapse = ", "), "}")

# ---- the tables built from other tables -----------------------------------------------------------

# One branch of `published_numbers`: the rows of published_cells that publish the value column `column`.
numbers_branch <- function(column) {
  str_glue(
    "select * exclude ({exclude}), '{column}' as stat, cast({column} as double) as value, ",
    "{column}_na_reason as na_reason from {{published_cells}} where {column}_na_reason <> 'not_in_source'",
    exclude = str_c(
      c(
        NUMBER_VALUES,
        str_c(NUMBER_VALUES, "_na_reason"),
        "middle50_pct_correct",
        "middle50_pct_correct_na_reason"
      ),
      collapse = ", "
    )
  )
}
#' @rdname OnSchools-internal
#' @export
# The tables that are made from the others by a query. They are written as parquet and described exactly like the others (a column that is
# also in another table keeps that table's description). Each entry: `needs` (the tables the query reads: the table is made only when they
# exist) and `sql`, in which {published_cells} stands for that table. The keys are in TABLE_KEYS.
DERIVED_TABLES <- list(
  published_numbers = list(
    needs = "published_cells",
    sql = str_c(
      map_chr(NUMBER_VALUES, numbers_branch),
      collapse = " union all "
    )
  ),
  schools = list(
    needs = "published_cells",
    sql = str_c(
      "select school_year, board_number, max(board_name) as board_name, school_number, ",
      "max(school_name) as school_name from {published_cells} where org_level = 'school' ",
      "group by school_year, board_number, school_number"
    )
  ),
  boards = list(
    needs = "published_cells",
    sql = str_c(
      "select school_year, board_number, max(board_name) as board_name, ",
      "cast(count(distinct case when org_level = 'school' then school_number end) as integer) as schools ",
      "from {published_cells} where org_level <> 'province' group by school_year, board_number"
    )
  ),
  coverage = list(
    needs = "published_cells",
    sql = str_c(
      "select school_year, assessment, product, release, cast(count(distinct source_file) as integer) as files, ",
      "cast(count(*) as integer) as cells, ",
      "cast(count(distinct org_level || '/' || board_number || '/' || school_number) as integer) as organisations ",
      "from {published_cells} group by school_year, assessment, product, release"
    )
  )
)
#' @rdname OnSchools-internal
#' @export
# The SQL of a derived table with the names of the tables it reads filled in (`names`: table -> name in the query).
derived_sql <- function(table, names) {
  str_glue_data(names, DERIVED_TABLES[[table]]$sql)
}
#' @rdname OnSchools-internal
#' @export
# The dictionary's descriptions as comments on the tables (views over their parquet files), the dictionary table and their columns. DuckDB
# shows them in duckdb_views(), duckdb_columns() and the COMMENT columns of information_schema.tables and .columns, where GUI tools read
# them. `schema`: the attached database the objects are in (one name, quoted as one identifier: "eqao", never "eqao.main"), or none for the
# default. A dictionary with a `schema` column (main or audit) names each object in its schema.
comment_catalog <- function(con, dictionary, schema = NULL) {
  prefix <- if (is.null(schema)) "" else str_c(sql_name(schema), ".")
  if (!"schema" %in% names(dictionary)) {
    dictionary$schema <- NA_character_
  }
  dictionary <- mutate(
    dictionary,
    name = if_else(is.na(.data$schema), sql_name(name), str_c(sql_name(.data$schema), ".", sql_name(name)))
  )
  objects <- dictionary |>
    filter(is.na(column_name), kind != "macro", !is.na(description))
  pwalk(objects, \(name, kind, description, ...) {
    DBI::dbExecute(
      con,
      str_c(
        "comment on ",
        kind,
        " ",
        prefix,
        name,
        " is ",
        sql_text(description)
      )
    )
  })
  columns <- dictionary |>
    filter(!is.na(column_name), !is.na(column_description))
  pwalk(columns, \(name, column_name, column_description, ...) {
    DBI::dbExecute(
      con,
      str_c(
        "comment on column ",
        prefix,
        name,
        ".",
        sql_name(column_name),
        " is ",
        sql_text(column_description)
      )
    )
  })
}

# ---- what a table holds: its school years and the values of its coded columns ----

# A coded column with more values than this is not listed.
#' @rdname OnSchools-internal
#' @export
CODED_LIMIT <- 60

# The text columns that are not codes: names, ids, numbers kept as text, free text. Their values are never listed.
NOT_CODED <- str_c(
  "_name$|_number$|^org_id$|_text$|_oen$|_id$|^first_name$|^last_name$|^date_of_birth$|^source_file$|^file_name$|^sha256$|^definition$|",
  "^source_column$|^label$|_pct_correct$|^school_year$"
)

# The values of the coded columns of one table, as one text per column (column_values): the distinct values in the order of the column's
# `<column>_order` where it has one, else alphabetical. Where the lists differ by assessment, the text has one list per assessment. A value
# of a student table on fewer than `min_rows` rows is left out, so a rare value cannot point to a student. `columns`: from DuckDB's
# describe.
#' @rdname OnSchools-internal
#' @export
coded_values <- function(con, schema, name, columns, min_rows = 0) {
  from <- str_c(sql_name(schema), ".", sql_name(name))
  coded <- columns$column_name[
    columns$column_type == "VARCHAR" & !str_detect(columns$column_name, NOT_CODED)
  ]
  by_assessment <- "assessment" %in% columns$column_name
  map_chr(set_names(coded), \(column) {
    q <- sql_name(column)
    n <- DBI::dbGetQuery(
      con,
      str_c("select count(*) as n from (select distinct ", q, " from ", from, " limit ", CODED_LIMIT + 1, ")")
    )$n
    if (n == 0 || n > CODED_LIMIT) {
      return(NA_character_)
    }
    order_by <- if (str_c(column, "_order") %in% columns$column_name) {
      str_c("min(", sql_name(str_c(column, "_order")), ") nulls last, ")
    } else {
      ""
    }
    group <- if (by_assessment && column != "assessment") "assessment" else "''"
    found <- DBI::dbGetQuery(
      con,
      str_c(
        "select ", group, " as part, ", q, " as value from ", from, " where ", q, " is not null ",
        "group by all having count(*) >= ", min_rows, " order by part, ", order_by, q
      )
    )
    one_list <- \(x) str_c(x, collapse = ", ")
    lists <- found |>
      summarise(values = one_list(.data$value), .by = "part")
    if (nrow(lists) == 0) {
      NA_character_
    } else if (n_distinct(lists$values) == 1) {
      lists$values[1]
    } else {
      str_c(lists$part, ": ", lists$values, collapse = "; ")
    }
  })
}

# The first and last school year of a table, or NA where it has no school_year.
#' @rdname OnSchools-internal
#' @export
school_years <- function(con, schema, name, columns) {
  if (!"school_year" %in% columns$column_name) {
    return(c(NA_character_, NA_character_))
  }
  years <- DBI::dbGetQuery(
    con,
    str_c("select min(school_year) as first, max(school_year) as last from ", sql_name(schema), ".", sql_name(name))
  )
  c(years$first, years$last)
}
