# The declarations of the Ministry's tables and the summary views (inst/spec/tables.yaml): one per table, checked by one function. The
# build checks every table it writes against its declaration, and every column of every source file against the declared homes and
# exclusions, so a change in the data or in a file stops the build.

#' @rdname OnSchools-internal
#' @export
table_declarations <- function(path = system.file("spec", "tables.yaml", package = "OnSchools", mustWork = TRUE)) {
  rlang::check_installed("yaml", "to read the declarations")
  yaml::read_yaml(path)
}

#' @rdname OnSchools-internal
#' @export
# The findings of table `name` (readable through `con`, in `schema` if given) against its declaration `declaration`: the columns in
# order and their types, the key never empty and unique, the values of the coded columns, and the school years. None when it matches.
# `schema` is written as given, so it can name a database and its schema ("eqao.audit").
check_declared <- function(con, name, declaration, schema = NULL) {
  table <- if (is.null(schema)) sql_name(name) else str_c(schema, ".", sql_name(name))
  count_of <- \(query) DBI::dbGetQuery(con, query)$n
  actual <- DBI::dbGetQuery(con, str_c("describe ", table))
  declared <- declaration$columns
  if (!identical(actual$column_name, names(declared))) {
    return(finding("error", "declared_columns", name, str_c(
      "the columns differ from the declaration. Not declared: ", str_c(setdiff(actual$column_name, names(declared)), collapse = ", "),
      ". Missing: ", str_c(setdiff(names(declared), actual$column_name), collapse = ", "), ". Or the order differs."
    )))
  }
  wrong_type <- names(declared)[actual$column_type != map_chr(declared, "type")]
  key_names <- sql_name(declaration$key)
  key <- str_c(key_names, collapse = ", ")
  empty_key <- count_of(str_c("select count(*) as n from ", table, " where ", str_c(key_names, " is null", collapse = " or ")))
  repeated <- count_of(str_c("select count(*) as n from (select ", key, " from ", table, " group by all having count(*) > 1)"))
  unknown <- imap(compact(map(declared, "values")), \(values, column) {
    DBI::dbGetQuery(con, str_c(
      "select distinct ", sql_name(column), "::varchar as v from ", table, " where ", sql_name(column), " is not null and ",
      sql_name(column), "::varchar not in (", str_c(sql_text(values), collapse = ", "), ")"
    ))$v
  }) |>
    compact()
  years <- declaration$school_years
  actual_years <- if (!is.null(years)) {
    DBI::dbGetQuery(con, str_c("select min(school_year) as a, max(school_year) as b from ", table))
  }
  bind_rows(
    if (length(wrong_type)) {
      finding("error", "declared_types", name, str_c("column(s) of another type than declared: ", str_c(wrong_type, collapse = ", ")))
    },
    if (empty_key > 0) finding("error", "key", name, str_c(empty_key, " row(s) with an empty key column")),
    if (repeated > 0) finding("error", "key", name, str_c(repeated, " key(s) repeated")),
    imap(unknown, \(v, column) {
      finding("error", "declared_values", str_c(name, ".", column), str_c("value(s) not declared: ", str_c(head(v, 5), collapse = ", ")))
    }) |>
      list_rbind(),
    if (!is.null(years) && !identical(c(actual_years$a, actual_years$b), unlist(years))) {
      finding(
        "error", "declared_years", name,
        str_c("school years ", actual_years$a, " to ", actual_years$b, ", declared ", years[[1]], " to ", years[[2]])
      )
    },
    no_findings()
  )
}

#' @rdname OnSchools-internal
#' @export
# The finding for the columns of source file `source` (a name under `sources:`) that the declarations neither home nor exclude. `header`:
# the file's column names as read.
check_source_columns <- function(source, header, declarations = table_declarations()) {
  declared <- declarations$sources[[source]]
  if (is.null(declared)) stop("no source ", source, " is declared", call. = FALSE)
  unknown <- setdiff(str_squish(header), c(names(declared$home), names(declared$excluded)))
  if (length(unknown) == 0) {
    return(no_findings())
  }
  finding("error", "source_columns", source, str_c("column(s) neither kept nor excluded by name: ", str_c(unknown, collapse = "; ")))
}

#' @rdname OnSchools-internal
#' @export
# The descriptions of the declared tables `tables`, as describe_tables() takes them: `table_docs`, a named vector, and `column_docs`, a list
# of named vectors by table.
declared_docs <- function(tables, declarations = table_declarations()) {
  declared <- declarations$tables[tables]
  list(
    table_docs = map_chr(declared, "description"),
    column_docs = map(declared, \(d) map_chr(d$columns, "description"))
  )
}
