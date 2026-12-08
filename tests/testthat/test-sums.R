# The sums the published figures obey (sums.R). Each check finds nothing on a consistent fixture and an error on a doctored one; most also
# show that a group with a withheld number is skipped.
con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
withr::defer(DBI::dbDisconnect(con, shutdown = TRUE), teardown_env())
lazy <- function(df) {
  name <- basename(tempfile("t"))
  copy_to(con, df, name, overwrite = TRUE)
  tbl(con, name)
}
# one board (B1) with two schools, and the province, in one year, assessment and subject
org <- function(assessment = "G3", eligibility = "none") {
  tibble(
    school_year = "2023-2024", release = "unsuppressed", assessment, eligibility, administration = "none", language = "en",
    org_level = c("school", "school", "board", "province"), board_number = c("B1", "B1", "B1", "none"),
    school_number = c("S1", "S2", "none", "none"),
    subject = "reading"
  )
}
# levels: each school has 1, 2, 3, 4 students at levels 1 to 4 (10 students), the board 20 and the province 20
levels_of <- function(o = org()) {
  scale <- c(1L, 1L, 2L, 2L)
  cross_join(mutate(o, k = scale), tibble(outcome = c("level_1", "level_2", "level_3", "level_4"), n = 1:4)) |>
    mutate(count = n * k, base_count = 10L * k) |>
    select(-n, -k)
}
results_of <- function(o = org()) {
  mutate(o, fully_participating_count = 10L * c(1L, 1L, 2L, 2L), met_standard_count = 7L * c(1L, 1L, 2L, 2L))
}
errors <- \(f) filter(f, severity == "error")

test_that("consistent tables give no finding", {
  part <- cross_join(org(), tibble(status = c("participating", "exempt"), n = c(9L, 1L))) |>
    mutate(count = n, base_count = 10L) |>
    select(-n)
  expect_equal(nrow(sum_participation(lazy(part))), 0L)
  expect_equal(nrow(sum_levels(lazy(levels_of()), "levels")), 0L)
  expect_equal(nrow(sum_met_standard(lazy(results_of()), lazy(levels_of()))), 0L)
  expect_equal(nrow(sum_board_schools(lazy(results_of()))), 0L)
})

test_that("participation must add up to the registered students (Grade 10 without the exempt; a province row may be one off)", {
  part <- \(o, registered, participating = 9L, exempt = 1L) {
    cross_join(o, tibble(status = c("participating", "exempt"), count = c(participating, exempt))) |> mutate(base_count = registered)
  }
  expect_equal(nrow(sum_participation(lazy(part(org(), 10L)))), 0L)
  off <- errors(sum_participation(lazy(part(org(), 11L))))
  expect_equal(off$check, "sum_participation")
  expect_match(off$message, "^3 group\\(s\\)") # the province row is one off: tolerated
  expect_match(off$message, "G3 2023-2024 board B1 reading: 10 against 11")
  # Grade 10: the registered count is the statuses without the exempt
  expect_equal(nrow(sum_participation(lazy(part(org("G10", "first_time_eligible"), 9L)))), 0L)
  expect_equal(nrow(errors(sum_participation(lazy(part(org("G10", "first_time_eligible"), 10L))))), 1L)
  # one student off: tolerated on the province row only
  one_off <- part(org(), 10L) |> mutate(base_count = if_else(org_level %in% c("province", "school"), 11L, base_count))
  expect_match(errors(sum_participation(lazy(one_off)))$message, "^2 group\\(s\\)")
  # the open-data build tolerates one student at every level, but two are still an error
  expect_equal(nrow(sum_participation(lazy(one_off), c("province", "board", "school"))), 0L)
  expect_equal(nrow(errors(sum_checks(list(participation = lazy(one_off)), c("province", "board", "school")))), 0L)
  two_off <- part(org(), 10L) |> mutate(base_count = if_else(org_level == "province", 12L, base_count))
  expect_match(errors(sum_participation(lazy(two_off)))$message, "^1 group\\(s\\).*province reading: 10 against 12")
  expect_match(errors(sum_participation(lazy(two_off), c("province", "board", "school")))$message, "^1 group\\(s\\)")
  # a withheld status: the group is not checked
  withheld <- part(org(), 11L) |> mutate(count = if_else(status == "exempt", NA_integer_, count))
  expect_equal(nrow(sum_participation(lazy(withheld))), 0L)
})

test_that("outcomes that do not add up to the fully participating students are an error, in levels and levels_by_group", {
  doctored <- levels_of() |> mutate(count = if_else(school_number == "S2" & outcome == "level_4", 5L, count))
  off <- errors(sum_levels(lazy(doctored), "levels"))
  expect_equal(off$where, "levels")
  expect_match(off$message, "^1 group\\(s\\).*school S2 reading: 11 against 10")
  by_group <- doctored |> mutate(subgroup = "female")
  expect_equal(errors(sum_levels(lazy(by_group), "levels_by_group"))$where, "levels_by_group")
  # a withheld outcome: not checked
  expect_equal(nrow(sum_levels(lazy(mutate(doctored, count = if_else(outcome == "level_1", NA_integer_, count))), "levels")), 0L)
})

test_that("met_standard_count that is not level 3 plus level 4 (Grade 10: successful) is an error", {
  doctored <- results_of() |> mutate(met_standard_count = if_else(org_level == "board", 13L, met_standard_count))
  expect_match(errors(sum_met_standard(lazy(doctored), lazy(levels_of())))$message, "^1 group\\(s\\).*board B1 reading: 13 against 14")
  g10 <- org("G10", "first_time_eligible")
  g10_levels <- cross_join(g10, tibble(outcome = c("successful", "not_yet_successful"), count = c(8L, 2L))) |> mutate(base_count = 10L)
  expect_equal(nrow(sum_met_standard(lazy(mutate(g10, met_standard_count = 8L)), lazy(g10_levels))), 0L)
  expect_equal(nrow(errors(sum_met_standard(lazy(mutate(g10, met_standard_count = 10L)), lazy(g10_levels)))), 1L)
})

test_that("a board that is not the sum of its schools is an error, unless a school's figure is withheld", {
  doctored <- results_of() |> mutate(fully_participating_count = if_else(org_level == "board", 21L, fully_participating_count))
  expect_match(errors(sum_board_schools(lazy(doctored)))$message, "^1 group\\(s\\).*board B1 reading: 21 against 20")
  withheld <- doctored |> mutate(fully_participating_count = if_else(school_number == "S1", NA_integer_, fully_participating_count))
  expect_equal(nrow(sum_board_schools(lazy(withheld))), 0L)
})

cells_of <- function(last_year = 5L, two_years_ago = 99L) {
  key <- set_names(rep("none", length(RESULTS_KEY)), RESULTS_KEY) |> as.list() |> as_tibble() |> select(-school_year, -reporting_window)
  key <- mutate(
    key,
    assessment = "G3", org_level = "board", board_number = "B1", indicator = "overall_achievement", category = "level_3", product = "cohort"
  )
  bind_rows(
    mutate(key, school_year = "2023-2024", data_year = "2023-2024", reporting_window = "current", count = 5L),
    mutate(key, school_year = "2024-2025", data_year = "2024-2025", reporting_window = "current", count = 6L),
    mutate(key, school_year = "2024-2025", data_year = "2023-2024", reporting_window = "last_year", count = last_year),
    mutate(key, school_year = "2025-2026", data_year = "2023-2024", reporting_window = "two_years_ago", count = two_years_ago)
  )
}

test_that("a last_year cell that differs from the earlier year's current cell is an error; two_years_ago is not checked", {
  expect_equal(nrow(sum_windows(lazy(cells_of()))), 0L)
  expect_match(
    errors(sum_windows(lazy(cells_of(last_year = 4L))))$message,
    "^1 group\\(s\\).*G3 2024-2025 board B1 overall_achievement level_3: 4 against 5"
  )
})

test_that("a cohort file's level count that differs from levels is an error", {
  key <- set_names(rep("none", length(RESULTS_KEY)), RESULTS_KEY) |> as.list() |> as_tibble()
  cohort <- mutate(
    key,
    school_year = "2023-2024", release = "unsuppressed", assessment = "G3", language = "en", org_level = "board", board_number = "B1",
    subject = "reading", product = "cohort", reporting_window = "current", indicator = "g6_achievement", category = "level_3", count = 6L
  )
  expect_equal(nrow(sum_cohort_levels(lazy(cohort), lazy(levels_of()))), 0L)
  off <- errors(sum_cohort_levels(lazy(mutate(cohort, count = 7L)), lazy(levels_of())))
  expect_match(off$message, "^1 group\\(s\\).*board B1 reading level_3: 7 against 6")
  # another indicator is not a level distribution
  expect_equal(nrow(sum_cohort_levels(lazy(mutate(cohort, count = 7L, indicator = "overall_achievement")), lazy(levels_of()))), 0L)
})

test_that("transitions that do not add up to the matched students are an error", {
  o <- org() |> mutate(cohort = "g3_to_g6")
  transitions <- cross_join(o, tibble(from_outcome = c("level_3", "level_4"), to_outcome = "level_3", count = c(4L, 5L)))
  expect_equal(nrow(sum_transitions(lazy(mutate(o, cohort_matched_count = 9L)), lazy(transitions))), 0L)
  off <- errors(sum_transitions(lazy(mutate(o, cohort_matched_count = if_else(org_level == "school", 8L, 9L))), lazy(transitions)))
  expect_equal(off$where, "cohort_transitions")
  expect_match(off$message, "^2 group\\(s\\).*school S1 reading g3_to_g6: 9 against 8")
  withheld <- transitions |> mutate(count = if_else(from_outcome == "level_3", NA_integer_, count))
  expect_equal(nrow(sum_transitions(lazy(mutate(o, cohort_matched_count = 8L)), lazy(withheld))), 0L)
})

test_that("sum_checks runs only the sums whose tables exist, and every finding is an error", {
  expect_equal(nrow(sum_checks(list())), 0L)
  doctored <- levels_of() |> mutate(count = count + 1L)
  f <- sum_checks(list(levels = lazy(doctored), results = lazy(results_of())))
  expect_setequal(f$check, c("sum_levels", "sum_met_standard"))
  expect_true(all(f$severity == "error"))
})
