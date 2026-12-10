con <- DBI::dbConnect(duckdb::duckdb())
withr::defer(DBI::dbDisconnect(con, shutdown = TRUE))
columns_of_table <- \(name) DBI::dbGetQuery(con, paste0("describe main.", name))

test_that("a coded column lists its values in their order; a long one and a non-coded one are not listed", {
  DBI::dbWriteTable(con, "t", tibble::tibble(
    level = rep(c("low", "high"), 50), level_order = rep(c(1L, 2L), 50), many = paste0("v", 1:100), school_name = "x"
  ))
  values <- coded_values(con, "main", "t", columns_of_table("t"))
  expect_equal(values[["level"]], "low, high")
  expect_true(is.na(values[["many"]]))
  expect_false("school_name" %in% names(values))
})

test_that("min_rows leaves out a rare value, and a column of only rare values is not listed", {
  DBI::dbWriteTable(con, "s", tibble::tibble(grade = c(rep("g3", 6), "g9"), rare = paste0("r", 1:7)))
  values <- coded_values(con, "main", "s", columns_of_table("s"), min_rows = 5)
  expect_equal(values[["grade"]], "g3")
  expect_true(is.na(values[["rare"]]))
  expect_equal(coded_values(con, "main", "s", columns_of_table("s"))[["grade"]], "g3, g9")
})

test_that("NULL is not a value, and the lists are split by assessment where they differ", {
  DBI::dbWriteTable(con, "n", tibble::tibble(
    assessment = c("G3", "G3", "G9", "G9"), empty = NA_character_, answer = c("yes", NA, "no", "no")
  ))
  values <- coded_values(con, "main", "n", columns_of_table("n"))
  expect_true(is.na(values[["empty"]]))
  expect_equal(values[["answer"]], "G3: yes; G9: no")
})
