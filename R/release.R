# The release: one parquet file per analysts' table, each describing itself in its footer, and a manifest (manifest.json) that lists
# them with their rows, size, sha256 and column descriptions. The build writes it from its own database, onschools_download()
# fetches it, and onschools_connect() reads it.
#
# Three things stay the same from one release to the next, because saved scripts and pages build addresses from them:
# - a table's file is `<table>.parquet`, one file per table: never renamed, never split;
# - the release is published under a tag equal to its manifest's version (a date, `2026-12-13`), and a published file is never
#   replaced under its tag;
# - the files sit flat in the release, beside manifest.json.

ATTRIBUTION <- paste(
  "Contains information licensed under the Open Government Licence - Ontario",
  "(https://www.ontario.ca/page/open-government-licence-ontario).",
  "The assessment data of the Education Quality and Accountability Office is used under licence."
)

#' @rdname OnSchools-internal
#' @export
# Writes the release of `tables` (names readable through `con`) into `dir`: `<table>.parquet` and `manifest.json`. Each table's and
# column's description comes from the `dictionary` table of `con`; `keys` (a named list) gives a table's key, and the key must be unique.
# `board`: a board number, for the sample: only that board's rows and the province's.
write_release <- function(con, dir, tables, version, keys = list(), board = NULL) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  dictionary <- DBI::dbGetQuery(con, "select * from dictionary")
  entries <- map(tables, \(table) write_table(con, dir, table, dictionary, keys[[table]], board))
  manifest <- list(version = version, created = format(Sys.Date()), attribution = ATTRIBUTION, tables = entries)
  write_manifest(manifest, dir)
  files <- map(entries, \(entry) entry[c("table", "file", "description", "key", "rows", "bytes", "sha256")]) |>
    map(as_tibble) |>
    list_rbind()
  invisible(files)
}

# The manifest is JSON, so that any language reads it (jsonlite in R and webR, DuckDB's read_json, Python, JavaScript).
write_manifest <- function(manifest, dir) {
  jsonlite::write_json(manifest, file.path(dir, "manifest.json"), auto_unbox = TRUE, pretty = TRUE, digits = NA, null = "null")
}

# A manifest as a list: the tables as a list of entries, each entry's columns as a list too.
read_manifest <- function(file) {
  jsonlite::read_json(file, simplifyVector = FALSE)
}

# The columns the big tables are sorted by, where they have them: the filters people use most. Sorted, the minimum and maximum each
# row group records let a reader (DuckDB, Arrow, a reader over HTTP) skip the row groups a filter rules out.
SORT_COLUMNS <- c("school_year", "board_number", "school_number")

# The types a release may hold: plain types every parquet reader knows (nanoparquet, which webR runs, included).
PLAIN_TYPES <- c("VARCHAR", "BOOLEAN", "TINYINT", "SMALLINT", "INTEGER", "BIGINT", "FLOAT", "DOUBLE", "DATE")

write_table <- function(con, dir, table, dictionary, key, board) {
  described <- filter(dictionary, .data$name == table)
  if (nrow(described) == 0) stop("no description of the table ", table, call. = FALSE)
  columns <- DBI::dbListFields(con, table)
  query <- str_c("select * from ", sql_name(table), board_filter(board, columns))
  check_key(con, query, table, key)
  types <- check_types(con, query, table)
  sort_by <- intersect(SORT_COLUMNS, columns)
  if (length(sort_by) > 0) query <- str_c(query, " order by ", str_c(sql_name(sort_by), collapse = ", "))
  file <- str_c(table, ".parquet")
  metadata <- c(
    description = described$description[1],
    key = str_c(key, collapse = ", "),
    attribution = ATTRIBUTION,
    with(filter(described, !is.na(.data$column_name)), set_names(column_description, str_c("column.", column_name)))
  )
  DBI::dbExecute(con, str_glue(
    "copy ({query}) to {sql_text(file.path(dir, file))} ",
    "(format parquet, compression zstd, kv_metadata {kv_metadata(metadata)})"
  ))
  column_docs <- with(filter(described, !is.na(.data$column_name)), set_names(column_description, column_name))
  list(
    table = table,
    file = file,
    description = described$description[1],
    key = str_c(key, collapse = ", "),
    rows = as.integer(DBI::dbGetQuery(con, str_glue("select count(*) as n from ({query})"))$n),
    bytes = file.size(file.path(dir, file)),
    sha256 = unname(tools::sha256sum(file.path(dir, file))),
    columns = map2(names(types), unname(types), \(name, type) {
      text <- unname(column_docs[name])
      list(name = name, type = type, description = if (is.na(text)) NULL else text)
    })
  )
}

# The column types of a query, as a named vector; stops when one is not a plain type.
check_types <- function(con, query, table) {
  described <- DBI::dbGetQuery(con, str_c("describe ", query))
  types <- set_names(described$column_type, described$column_name)
  odd <- types[!types %in% PLAIN_TYPES]
  if (length(odd) > 0) {
    stop("the release cannot hold the type of ", table, ".", str_c(names(odd), " (", odd, ")", collapse = ", "), call. = FALSE)
  }
  types
}

# The sample's rows: one board's, and the province's where a table has them.
board_filter <- function(board, columns) {
  if (is.null(board) || !"board_number" %in% columns) {
    return("")
  }
  province <- if ("org_level" %in% columns) " or org_level = 'province'" else ""
  str_c(" where board_number = ", sql_text(board), province)
}

check_key <- function(con, query, table, key) {
  if (length(key) == 0) {
    return(invisible())
  }
  repeated <- DBI::dbGetQuery(con, str_glue(
    "select count(*) as n from (select {str_c(sql_name(key), collapse = ', ')} from ({query}) group by all having count(*) > 1)"
  ))$n
  if (repeated > 0) stop("the key of ", table, " repeats in ", repeated, " groups", call. = FALSE)
}
