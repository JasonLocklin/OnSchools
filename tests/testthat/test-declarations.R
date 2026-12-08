declarations <- table_declarations()

test_that("every source column's home is a declared column", {
  homes <- unlist(map(declarations$sources, "home"))
  declared <- unlist(imap(declarations$tables, \(t, name) str_c(name, ".", names(t$columns))))
  expect_equal(setdiff(homes, declared), character())
})

test_that("every declaration has a description, a key among its columns, known types and a years range or a snapshot", {
  types <- c("VARCHAR", "INTEGER", "DOUBLE", "DATE") # a yes/no is INTEGER 0/1, never BOOLEAN (mean() of a BOOLEAN fails in DuckDB)
  iwalk(declarations$tables, \(t, name) {
    expect_true(nzchar(t$description), label = name)
    expect_true(all(t$key %in% names(t$columns)), label = name)
    expect_true(all(map_chr(t$columns, "type") %in% types), label = name)
    expect_true(all(nzchar(map_chr(t$columns, "description"))), label = name)
    expect_true(isTRUE(t$snapshot) || length(t$school_years) == 2, label = name)
  })
})

test_that("every name is snake_case and every key is one the code reads (a misspelled `schema` or `values` would pass unseen)", {
  all_names <- c(names(declarations$tables), unlist(map(declarations$tables, \(t) names(t$columns)), use.names = FALSE))
  expect_equal(all_names[!str_detect(all_names, "^[a-z][a-z0-9]*(_[a-z0-9]+)*$")], character())
  keys <- \(entries) unique(unlist(map(entries, names)))
  expect_in(names(declarations), c("tables", "sources"))
  expect_in(keys(declarations$tables), c("description", "key", "school_years", "snapshot", "schema", "view", "columns"))
  expect_in(unlist(map(declarations$tables, \(t) keys(t$columns))), c("description", "type", "values"))
  expect_in(keys(declarations$sources), c("file", "home", "excluded"))
})

local_table <- function(sql, env = parent.frame()) {
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con), envir = env)
  DBI::dbExecute(con, str_c("create table t as select * from (values ", sql, ") v(school_year, school_number, level)"))
  con
}
declared <- list(
  key = list("school_year", "school_number"), school_years = list("2024-2025", "2025-2026"),
  columns = list(
    school_year = list(type = "VARCHAR"), school_number = list(type = "VARCHAR"),
    level = list(type = "VARCHAR", values = list("elementary", "secondary"))
  )
)

test_that("check_declared() finds nothing in a table that matches", {
  con <- local_table("('2024-2025', '000001', 'elementary'), ('2025-2026', '000001', null)")
  expect_equal(nrow(check_declared(con, "t", declared)), 0)
})

test_that("check_declared() finds a repeated or empty key, an undeclared value and other years", {
  con <- local_table("('2024-2025', '000001', 'elementary'), ('2024-2025', '000001', 'middle'), ('2024-2025', null, null)")
  found <- check_declared(con, "t", declared)
  expect_setequal(found$check, c("key", "key", "declared_values", "declared_years"))
  expect_match(found$message[found$check == "declared_values"], "middle")
})

test_that("check_declared() finds columns in another order or of another type", {
  con <- local_table("('2024-2025', '000001', 'elementary'), ('2025-2026', '000001', 'elementary')")
  reordered <- declared
  reordered$columns <- declared$columns[c(2, 1, 3)]
  expect_equal(check_declared(con, "t", reordered)$check, "declared_columns")
  retyped <- declared
  retyped$columns$level$type <- "INTEGER"
  expect_equal(check_declared(con, "t", retyped)$check, "declared_types")
})

test_that("check_source_columns() names a column neither kept nor excluded", {
  expect_equal(nrow(check_source_columns("shsm", c("MIDENT", " Sector ", "Age_of_Program_in_25-26", "City"))), 0)
  found <- check_source_columns("shsm", c("MIDENT", "Principal"))
  expect_equal(found$check, "source_columns")
  expect_match(found$message, "Principal")
  expect_error(check_source_columns("no_such_file", "x"), "no source")
})

test_that("declared_docs() gives the descriptions of the tables asked for", {
  docs <- declared_docs(c("enrolment", "school_summary"), declarations)
  expect_named(docs$table_docs, c("enrolment", "school_summary"))
  expect_true("enrolment_year" %in% names(docs$column_docs$school_summary))
})

test_that("check_declared() reads a table in a schema named with its database", {
  con <- local_table("('2024-2025', '000001', 'elementary'), ('2025-2026', '000001', 'elementary')")
  DBI::dbExecute(con, "create schema audit")
  DBI::dbExecute(con, "create table audit.t as select * from t")
  expect_equal(nrow(check_declared(con, "t", declared, schema = "memory.audit")), 0)
})
