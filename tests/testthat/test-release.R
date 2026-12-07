test_that("a release has one self-describing parquet file per table and a manifest with their sha256", {
  r <- local_release()
  release <- file.path(r$dir, "2026-01-01")
  files <- write_release(r$con, release, c("results", "boards"), "2026-01-01", keys = list(boards = "board_number"))
  expect_equal(files$rows, c(3, 2))
  manifest <- read_manifest(file.path(release, "manifest.json"))
  expect_equal(manifest$version, "2026-01-01")
  expect_equal(manifest$tables[[2]]$sha256, unname(tools::sha256sum(file.path(release, "boards.parquet"))))
  expect_equal(manifest$tables[[2]]$bytes, file.size(file.path(release, "boards.parquet")))
  expect_equal(manifest$tables[[2]]$rows, 2)
  results <- manifest$tables[[1]]$columns
  expect_equal(map_chr(results, "name"), c("board_number", "org_level", "met_standard_percent"))
  expect_equal(map_chr(results, "type"), c("VARCHAR", "VARCHAR", "DOUBLE"))
  expect_equal(results[[3]]$description, "Share at the standard.")
  expect_null(results[[2]]$description)
  footer <- parquet_footer(r$con, file.path(release, "results.parquet"))
  expect_equal(footer[["column.met_standard_percent"]], "Share at the standard.")
  expect_match(footer[["attribution"]], "Open Government Licence")
})

test_that("the release refuses a key that repeats and a table with no description", {
  r <- local_release()
  expect_error(write_release(r$con, r$dir, "results", "v", keys = list(results = "org_level")), "repeats")
  DBI::dbExecute(r$con, "create table other as select 1 as a")
  expect_error(write_release(r$con, r$dir, "other", "v"), "no description")
})

test_that("the sample keeps one board's rows and the province's", {
  r <- local_release()
  files <- write_release(r$con, r$dir, "results", "v", board = "B1")
  expect_equal(files$rows, 2)
})

test_that("a release's rows are sorted by year, board and school where the table has them", {
  r <- local_release()
  DBI::dbExecute(r$con, "create table sorted as select * from (values
    ('2024-2025', 'B2', 'S3'), ('2023-2024', 'B2', 'S1'), ('2024-2025', 'B1', 'S2')) t(school_year, board_number, school_number)")
  DBI::dbExecute(r$con, "insert into dictionary values ('sorted', 'table', 'Sorted.', null, null)")
  write_release(r$con, r$dir, "sorted", "v")
  rows <- DBI::dbGetQuery(r$con, str_glue("select * from read_parquet('{file.path(r$dir, 'sorted.parquet')}')"))
  expect_equal(rows$school_number, c("S1", "S2", "S3"))
  file <- file.path(r$dir, "sorted.parquet")
  compression <- DBI::dbGetQuery(r$con, str_glue("select distinct compression from parquet_metadata('{file}')"))
  expect_equal(toupper(compression$compression), "ZSTD")
})

test_that("the release refuses a type that not every parquet reader knows", {
  r <- local_release()
  DBI::dbExecute(r$con, "create table odd as select 1::uhugeint as big, [1, 2] as list")
  DBI::dbExecute(r$con, "insert into dictionary values ('odd', 'table', 'Odd.', null, null)")
  expect_error(write_release(r$con, r$dir, "odd", "v"), "odd.big \\(UHUGEINT\\), list \\(INTEGER\\[\\]\\)")
})

test_that("a release connects with its descriptions from the manifest, and its footer still has them", {
  r <- local_release()
  release <- file.path(r$dir, "2026-01-01")
  write_release(r$con, release, c("results", "boards"), "2026-01-01")
  local_mocked_bindings(parquet_footer = \(con, file) stop("the footer was read"))
  con <- suppressMessages(onschools_connect(dir = release))
  withr::defer(DBI::dbDisconnect(con))
  expect_equal(onschools_describe(con, "results")$description[3], "Share at the standard.")
  expect_equal(onschools_tables(con)$description, c("One row per board.", "One row per organization."))
})
