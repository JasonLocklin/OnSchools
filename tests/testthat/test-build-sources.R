test_that("check_downloads finds missing and different files and stops the build", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "data_raw"))
  writeLines("a", file.path(root, "data_raw", "a.csv"))
  writeLines("b", file.path(root, "data_raw", "b.csv"))
  manifest <- file.path(root, "sources.yaml")
  yaml::write_yaml(list(sources = list(list(folder = "data_raw", files = list(
    list(file = "a.csv", sha512 = digest::digest(file = file.path(root, "data_raw", "a.csv"), algo = "sha512")),
    list(file = "b.csv", sha512 = "0"),
    list(file = "c.csv", sha512 = "0")
  )))), manifest)
  checked <- check_downloads(root, manifest, stop = FALSE)
  expect_equal(checked$status, c("ok", "different", "missing"))
  expect_error(check_downloads(root, manifest), "2 source file")
})

test_that("check_downloads checks only the folders asked for, and refuses one the manifest does not have", {
  root <- withr::local_tempdir()
  manifest <- file.path(root, "sources.yaml")
  yaml::write_yaml(list(sources = list(
    list(folder = "data_raw", files = list(list(file = "a.csv", sha512 = "0"))),
    list(folder = "definitions", files = list(list(file = "d.xlsx", sha512 = "0")))
  )), manifest)
  expect_equal(check_downloads(root, manifest, stop = FALSE, folders = "definitions")$file, "d.xlsx")
  expect_error(check_downloads(root, manifest, folders = "definitions"), "definitions/d.xlsx \\(missing\\)")
  expect_error(check_downloads(root, manifest, folders = "census"), "no folder census")
})

test_that("the shipped manifest names every file with a SHA-512", {
  sources <- yaml::read_yaml(system.file("manifest", "sources.yaml", package = "OnSchools"))$sources
  hashes <- unlist(map(sources, \(group) map_chr(group$files, "sha512")))
  expect_true(all(nchar(hashes) == 128))
})

test_that("school names are fixed only while the published name is the known wrong one", {
  expect_equal(fix_school_name("Forest City  Public School Public School", "203521"), "Forest City Public School")
  expect_equal(fix_school_name("Forest City Public School", "203521"), "Forest City Public School")
  expect_equal(fix_school_name("Forest City Public School Public School", "999999"), "Forest City Public School Public School")
  expect_equal(has_name_error(c("Hillside Public School Public School", "St. Mary (Kitchener)", "St. Mary(K)", "Plain School")),
               c(TRUE, FALSE, TRUE, FALSE))
  expect_false(any(has_name_error(school_name_fixes()$fixed_name)))
})

test_that("an area with two sets of parents stops the build", {
  attributes <- data.frame(DAUID = c("1", "1", "2"), CTUID = c("a", "b", "c"), CSDUID = "x", CDUID = "y", PRUID = "35")
  expect_error(area_parents(attributes), "two sets of parents")
  expect_equal(nrow(area_parents(attributes[-2, ])), 2)
})

test_that("the dictionary rows of a written table: one for the table, one per column", {
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con))
  DBI::dbExecute(con, "create table t as select 1 as a, 'x' as b")
  rows <- describe_tables(con, c(t = "One row."), c(a = "The a.", b = "The b."))
  expect_equal(rows$column_name, c(NA, "a", "b"))
  expect_equal(rows$column_description, c(NA, "The a.", "The b."))
})
