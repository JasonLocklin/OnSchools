#' Connect to the data
#'
#' Opens a DuckDB connection with one view per table of the data. Each table and column carries its description as a comment. Read
#' a table with `dplyr::tbl(con, "results")`. The table stays out of memory until you [dplyr::collect()] it.
#'
#' @param sample Use the small sample that comes with the package (one school board and the province) in place of the downloaded
#'   data.
#' @param dir A folder of the data to open in place of the downloaded release. It can be a release's folder, or a school board's own
#'   dataset built by eqaoetl (`data/public` or `data/restricted`). The board's parquet files describe themselves the same way. Every
#'   parquet file of the folder is a view in the schema `main`. The views and macros that only the dataset's own database has
#'   (`schools`, `boards`, the schema `audit`) are not there: open `eqao.duckdb` for them.
#' @param version A release in the cache to open, as [onschools_cache()] lists it, in place of the latest. A script that names its
#'   version reads the same data every time it runs.
#' @return A DuckDB connection. Close it with `DBI::dbDisconnect(con)`.
#' @export
#' @examples
#' con <- onschools_connect(sample = TRUE)
#' onschools_tables(con)
#' DBI::dbDisconnect(con)
onschools_connect <- function(sample = FALSE, dir = NULL, version = NULL) {
  dir <- dir %||% if (sample) sample_path() else cached_release(version)
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  if (!file.exists(file.path(dir, "manifest.json"))) {
    # a board's folder has no manifest, and _findings.parquet is the build's
    files <- list.files(dir, "^[a-z][a-z0-9_]*\\.parquet$", full.names = TRUE)
    if (length(files) == 0) {
      DBI::dbDisconnect(con, shutdown = TRUE)
      stop("There is no manifest.json and no parquet file in ", dir, ".", call. = FALSE)
    }
    walk(files, \(file) add_view(con, str_remove(basename(file), "\\.parquet$"), file))
    return(con)
  }
  manifest <- read_manifest(file.path(dir, "manifest.json"))
  for (entry in manifest$tables) {
    add_view(con, entry$table, file.path(dir, entry$file), manifest_docs(entry))
  }
  attr(con, "onschools_version") <- manifest$version
  message("OnSchools data release ", manifest$version, if (sample) " (the sample)", ". ", manifest$attribution)
  con
}

sample_path <- function() {
  system.file("extdata", "sample", package = "OnSchools", mustWork = TRUE)
}

# The folder of a release in the cache: `version`'s, or the latest's.
cached_release <- function(version = NULL) {
  versions <- cached_versions()
  if (length(versions) == 0) {
    stop("No data is downloaded yet. Run onschools_download() first, or use onschools_connect(sample = TRUE).", call. = FALSE)
  }
  if (is.null(version)) {
    return(file.path(onschools_cache_path(), max(versions)))
  }
  if (!isTRUE(version %in% versions)) {
    stop("Release ", version, " is not in the cache. Download it with onschools_download(\"", version, "\").", call. = FALSE)
  }
  file.path(onschools_cache_path(), version)
}

# `docs`: the descriptions as a parquet footer holds them (`description`, `column.<name>`), from the manifest; else read from the footer.
add_view <- function(con, table, file, docs = NULL) {
  DBI::dbExecute(con, str_glue("create view {sql_name(table)} as select * from read_parquet({sql_text(file)})"))
  footer <- docs %||% parquet_footer(con, file)
  # a parquet file that does not describe itself still opens, without comments
  if ("description" %in% names(footer)) {
    DBI::dbExecute(con, str_glue("comment on view {sql_name(table)} is {sql_text(footer[['description']])}"))
  }
  columns <- footer[str_starts(names(footer), "column\\.")]
  columns <- columns[str_remove(names(columns), "^column\\.") %in% DBI::dbListFields(con, table)]
  iwalk(columns, \(text, key) {
    column <- str_remove(key, "^column\\.")
    DBI::dbExecute(con, str_glue("comment on column {sql_name(table)}.{sql_name(column)} is {sql_text(text)}"))
  })
}

# A manifest entry's descriptions, named as a footer names them; NULL for an entry that has no column descriptions.
manifest_docs <- function(entry) {
  if (is.null(entry$columns)) {
    return(NULL)
  }
  described <- keep(entry$columns, \(column) is.character(column$description))
  c(
    description = entry$description,
    set_names(map_chr(described, "description"), str_c("column.", map_chr(described, "name")))
  )
}

parquet_footer <- function(con, file) {
  kv <- DBI::dbGetQuery(con, str_glue("select decode(key) as key, decode(value) as value from parquet_kv_metadata({sql_text(file)})"))
  set_names(kv$value, kv$key)
}

#' The tables of the data
#'
#' @param con A connection from [onschools_connect()], or any DuckDB connection whose views in schema `main` carry their descriptions
#'   as comments. A school board's own dataset built by eqaoetl is one such connection.
#' @return A tibble with one row per table: its name, description, and the first and last school year it has rows for (`NA` for a
#'   table with no `school_year`). Line the tables up with these two years before you join them.
#' @export
#' @examples
#' con <- onschools_connect(sample = TRUE)
#' onschools_tables(con)
#' DBI::dbDisconnect(con)
onschools_tables <- function(con) {
  tables <- table_comments(con)
  years <- map(tables$table, \(table) school_years(con, "main", table, columns_of(con, table)))
  mutate(tables, first_school_year = map_chr(years, 1), last_school_year = map_chr(years, 2))
}

table_comments <- function(con) {
  sql <- str_c(
    "select view_name as table, comment as description from duckdb_views() ",
    "where not internal and schema_name = 'main' order by view_name"
  )
  DBI::dbGetQuery(con, sql) |>
    as_tibble()
}

columns_of <- function(con, table) {
  DBI::dbGetQuery(con, str_glue(
    "select column_name as column, data_type as type, comment as description from duckdb_columns() ",
    "where schema_name = 'main' and table_name = {sql_text(table)} order by column_index"
  )) |>
    as_tibble() |>
    mutate(column_name = .data$column, column_type = .data$type)
}

#' Describe a table's columns
#'
#' @inheritParams onschools_tables
#' @param table A table's name, as [onschools_tables()] lists it.
#' @return A tibble with one row per column of the table: its name, type, description and, for a coded column, its values.
#'   `values` lists them in the order of the table's `<column>_order` where it has one, with one list per assessment where the lists
#'   differ. It is `NA` for the other columns and for a column with more than 60 values.
#' @export
#' @examples
#' con <- onschools_connect(sample = TRUE)
#' onschools_describe(con, "results")
#' DBI::dbDisconnect(con)
onschools_describe <- function(con, table) {
  if (!table %in% table_comments(con)$table) stop("There is no table ", table, ". See onschools_tables().", call. = FALSE)
  columns <- columns_of(con, table)
  values <- coded_values(con, "main", table, columns)
  columns |>
    mutate(values = unname(values[.data$column])) |>
    select("column", "type", "description", "values")
}

#' Search the tables and columns
#'
#' Finds the tables and columns whose name or description contains a text.
#'
#' @inheritParams onschools_tables
#' @param text The text to look for. The search ignores case.
#' @return A tibble with one row per match: the table, the column (`NA` for a table's own description) and the description.
#' @export
#' @examples
#' con <- onschools_connect(sample = TRUE)
#' onschools_search(con, "enrolment")
#' DBI::dbDisconnect(con)
onschools_search <- function(con, text) {
  tables <- table_comments(con) |> mutate(column = NA_character_)
  columns <- map(tables$table, \(table) mutate(columns_of(con, table), table = table)) |> list_rbind()
  bind_rows(tables, columns) |>
    filter(
      str_detect(str_to_lower(coalesce(.data$column, .data$table)), fixed(str_to_lower(text))) |
        str_detect(str_to_lower(coalesce(.data$description, "")), fixed(str_to_lower(text)))
    ) |>
    select("table", "column", "description")
}
