test_that("the sample connects, with every table and column described", {
  con <- suppressMessages(onschools_connect(sample = TRUE))
  withr::defer(DBI::dbDisconnect(con))
  tables <- onschools_tables(con)
  expect_true(all(c("results", "questionnaire", "school_directory") %in% tables$table))
  expect_false(any(is.na(tables$description)))
  columns <- onschools_describe(con, "results")
  expect_true("met_standard_percent" %in% columns$column)
  expect_false(any(is.na(columns$description)))
  expect_error(onschools_describe(con, "no_such_table"), "no table")
})

test_that("a board's rows and the province's are in the sample", {
  con <- suppressMessages(onschools_connect(sample = TRUE))
  withr::defer(DBI::dbDisconnect(con))
  levels <- dplyr::tbl(con, "results") |> dplyr::distinct(org_level) |> dplyr::collect()
  expect_setequal(levels$org_level, c("school", "board", "province"))
})

test_that("search finds tables and columns by name or description", {
  con <- suppressMessages(onschools_connect(sample = TRUE))
  withr::defer(DBI::dbDisconnect(con))
  found <- onschools_search(con, "ENROLMENT")
  expect_true("enrolment" %in% found$table)
  expect_true(all(c("table", "column", "description") %in% names(found)))
})

test_that("connecting with nothing downloaded says what to do", {
  withr::local_envvar(ONSCHOOLS_CACHE_PATH = withr::local_tempdir())
  expect_error(onschools_connect(), "onschools_download")
})

test_that("only the views of schema main are listed and described, so another dataset's other schemas stay out", {
  con <- DBI::dbConnect(duckdb::duckdb())
  withr::defer(DBI::dbDisconnect(con, shutdown = TRUE))
  DBI::dbExecute(con, "create schema raw")
  DBI::dbExecute(con, "create view raw.a_file as select 1 as y")
  DBI::dbExecute(con, "create view results as select 1 as x")
  DBI::dbExecute(con, "comment on view results is 'Results.'")
  expected <- tibble::tibble(
    table = "results", description = "Results.", first_school_year = NA_character_, last_school_year = NA_character_
  )
  expect_equal(onschools_tables(con), expected)
  expect_equal(onschools_describe(con, "results")$column, "x")
  expect_error(onschools_describe(con, "a_file"), "no table")
})

test_that("a folder with no manifest opens with one view per parquet file, described from its footer", {
  dir <- withr::local_tempdir()
  con <- DBI::dbConnect(duckdb::duckdb())
  withr::defer(DBI::dbDisconnect(con, shutdown = TRUE))
  DBI::dbExecute(con, str_glue(
    "copy (select * from (values ('2023-2024', 'G3', 'level_1', 1), ('2024-2025', 'G3', 'level_2', 2), ('2024-2025', 'G6', 'level_1', 1)) ",
    "t(school_year, assessment, outcome, outcome_order)) to '{dir}/levels.parquet' ",
    "(format parquet, kv_metadata {{description: 'Levels.', 'column.outcome': 'The level.'}})"
  ))
  DBI::dbExecute(con, str_glue("copy (select 1 as x) to '{dir}/_findings.parquet' (format parquet)"))
  board <- onschools_connect(dir = dir)
  withr::defer(DBI::dbDisconnect(board, shutdown = TRUE))
  expected <- tibble::tibble(table = "levels", description = "Levels.", first_school_year = "2023-2024", last_school_year = "2024-2025")
  expect_equal(onschools_tables(board), expected)
  described <- onschools_describe(board, "levels")
  expect_equal(described$description[described$column == "outcome"], "The level.")
  expect_equal(described$values[described$column == "outcome"], "G3: level_1, level_2; G6: level_1") # per assessment, in outcome_order
  expect_equal(described$values[described$column == "assessment"], "G3, G6")
  expect_true(is.na(described$values[described$column == "school_year"]))
  expect_error(onschools_connect(dir = withr::local_tempdir()), "no parquet file")
})

test_that("a folder of parquet files without descriptions still opens", {
  dir <- withr::local_tempdir()
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con))
  DBI::dbExecute(con, sprintf("copy (select 1 as x) to '%s'", file.path(dir, "plain.parquet")))
  opened <- onschools_connect(dir = dir)
  withr::defer(DBI::dbDisconnect(opened))
  expect_equal(DBI::dbGetQuery(opened, "select x from plain")$x, 1)
})
