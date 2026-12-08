# The build's database: a DuckLake (the catalog `eqao_open.ducklake` and the data files `lake/` of one data folder). The data path is
# given on every attach, so the data folder can be moved whole.

#' @rdname OnSchools-internal
#' @export
attach_lake <- function(con, data_dir, read_only = TRUE) {
  data_dir <- normalizePath(data_dir, mustWork = TRUE)
  DBI::dbExecute(con, "INSTALL ducklake")
  DBI::dbExecute(con, "LOAD ducklake")
  # the paths quoted, so that a folder whose name has an apostrophe (o'brien) attaches too
  DBI::dbExecute(con, sprintf(
    "ATTACH %s AS eqao (DATA_PATH %s, OVERRIDE_DATA_PATH true%s)",
    sql_text(str_c("ducklake:", file.path(data_dir, "eqao_open.ducklake"))), sql_text(file.path(data_dir, "lake/")),
    if (read_only) ", READ_ONLY" else ""
  ))
  if (!read_only) DBI::dbExecute(con, "CALL eqao.set_option('parquet_compression', 'zstd')")
  invisible(con)
}

#' @rdname OnSchools-internal
#' @export
open_lake <- function(data_dir, read_only = TRUE) {
  con <- DBI::dbConnect(duckdb::duckdb())
  attach_lake(con, data_dir, read_only)
  DBI::dbExecute(con, "USE eqao")
  con
}
