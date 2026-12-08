# The summary views over small tables with the columns they read.
local_summary <- function(env = parent.frame()) {
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con), envir = env)
  run <- \(sql) DBI::dbExecute(con, sql)
  run("create table schools as select * from (values
    ('2024-2025', 'B1', 'One', '000001', 'First EQAO'), ('2025-2026', 'B1', 'One', '000001', 'First EQAO'),
    ('2025-2026', 'B1', 'One', '000003', 'Third'))
    v(school_year, board_number, board_name, school_number, school_name)")
  run("create table enrolment as select * from (values
    ('2024-2025', 'B1', 'One', '000001', 'First', 300, 'none'), ('2024-2025', 'B1', 'One', '000002', 'Second', null, 'suppressed'),
    ('2024-2025', 'B1', 'One', '000004', 'Fourth', null, 'not_in_source'))
    v(school_year, board_number, board_name, school_number, school_name, count, count_na_reason)")
  run("create table school_directory as select * from (values ('B1', 'One', '000001', 'First', 'elementary'))
    v(board_number, board_name, school_number, school_name, school_level)")
  run("create table demographics as select * from (values ('2023-2024', 'school', '000001', 'gifted', 2.0))
    v(school_year, org_level, school_number, indicator, percent)")
  run("create table results as select * from (values
    ('2025-2026', 'school', '000001', 'G3', 'reading', 'none', 'none', 'english', 70.0, 10, 7),
    ('2025-2026', 'school', '000003', 'G10', 'literacy', 'previously_eligible', 'overall', 'english', 40.0, 10, 4),
    ('2025-2026', 'province', 'none', 'G3', 'reading', 'none', 'none', 'english', 70.0, 100, 70),
    ('2025-2026', 'province', 'none', 'G3', 'reading', 'none', 'none', 'french', 80.0, 50, 40),
    ('2025-2026', 'province', 'none', 'G6', 'reading', 'none', 'none', 'english', 50.0, 100, 50),
    ('2025-2026', 'province', 'none', 'G6', 'reading', 'none', 'none', 'french', null, null, null),
    ('2025-2026', 'province', 'none', 'G10', 'literacy', 'first_time_eligible', 'overall', 'english', 80.0, 100, 80),
    ('2025-2026', 'province', 'none', 'G10', 'literacy', 'previously_eligible', 'overall', 'english', 40.0, 100, 40),
    ('2025-2026', 'province', 'none', 'G10', 'literacy', 'first_time_eligible', 'fall', 'english', 70.0, 50, 35))
    v(school_year, org_level, school_number, assessment, subject, eligibility, administration, language, met_standard_percent,
      fully_participating_count, met_standard_count)")
  create_summary_views(con)
  con
}
summary_of <- \(con, view) DBI::dbGetQuery(con, str_c("select * from ", view, " order by all")) |> as_tibble()

test_that("school_summary pairs each year with the latest Ministry year and names its schools", {
  rows <- summary_of(local_summary(), "school_summary")
  expect_equal(rows$school_year, c("2024-2025", "2024-2025", "2025-2026", "2025-2026", "2025-2026"))
  expect_equal(rows$school_number, c("000001", "000002", "000001", "000002", "000003"))
  expect_equal(rows$in_eqao_results, c(1L, 0L, 1L, 0L, 1L))
  expect_equal(rows$in_enrolment, c(1L, 1L, 1L, 1L, 0L))
  expect_equal(unique(rows$enrolment_year), "2024-2025")
  expect_equal(rows$enrolment_count_na_reason, c("none", "suppressed", "none", "suppressed", "not_in_source"))
  expect_equal(rows$demographics_year, rep("2023-2024", 5))
  expect_equal(rows$gifted_percent, c(2, NA, 2, NA, NA))
  expect_equal(rows$school_name[1], "First")
  expect_equal(rows$school_name[5], "Third")
  expect_equal(rows$g3_reading_met_standard_percent, c(NA, NA, 70, NA, NA))
  # Grade 10's headline is the first-time eligible students' figure, and this school has only previously eligible ones
  expect_true(all(is.na(rows$g10_literacy_met_standard_percent)))
})

test_that("province_summary adds the languages' counts, and Grade 10's eligibilities over both administrations", {
  rows <- summary_of(local_summary(), "province_summary")
  g3 <- filter(rows, assessment == "G3")
  expect_equal(c(g3$fully_participating_count, g3$met_standard_count, g3$met_standard_percent), c(150, 110, 73.3))
  expect_equal(filter(rows, assessment == "G10")$met_standard_percent, 60)
  expect_true(is.na(filter(rows, assessment == "G6")$met_standard_percent))
})

test_that("the views match their declarations", {
  con <- local_summary()
  declarations <- table_declarations()
  for (view in c("school_summary", "province_summary")) {
    actual <- DBI::dbGetQuery(con, str_c("describe ", view))
    expect_equal(actual$column_name, names(declarations$tables[[view]]$columns), label = view)
  }
})
