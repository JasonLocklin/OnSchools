# The queries of the derived and analysis tables, run on an empty published_cells with the spec's columns: every column they name exists.
empty_cells <- function(con) {
  columns <- names(tidy_spec()$dictionary$published_cells$columns)
  numeric <- columns %in% NUMBER_VALUES | str_detect(columns, "_order$|^is_")
  types <- if_else(numeric, "double", "varchar")
  DBI::dbExecute(con, str_c("create table published_cells (", str_c(sql_name(columns), " ", types, collapse = ", "), ")"))
}

test_that("every derived table's query runs on published_cells, and every home and exclusion names real columns", {
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con))
  empty_cells(con)
  for (table in names(DERIVED_TABLES)) {
    DBI::dbExecute(con, str_c("create view ", table, " as ", derived_sql(table, list(published_cells = "published_cells"))))
    expect_equal(nrow(DBI::dbGetQuery(con, str_c("select * from ", table))), 0, label = table)
  }
  cells <- list(published_cells = "published_cells")
  for (h in ANALYSIS_HOMES) {
    expect_equal(nrow(DBI::dbGetQuery(con, str_glue_data(cells, numbers_matching_sql(h$predicate, names(h$columns))))), 1, label = h$id)
    for (column in h$columns) {
      expect_equal(DBI::dbGetQuery(con, numbers_held_sql(h$table, column, h$where))$n, 0, label = h$id)
    }
  }
  for (x in ANALYSIS_EXCLUSIONS) {
    expect_equal(nrow(DBI::dbGetQuery(con, str_glue_data(cells, numbers_matching_sql(x$predicate)))), 1, label = x$id)
  }
  columns <- map(set_names(names(DERIVED_TABLES)), \(t) DBI::dbListFields(con, t))
  columns$students <- c("iprc_exceptionality", "delivery_mode", "braille_version", "audio_version", "print_version")
  columns$student_results <- "include_school"
  columns$published_cells <- DBI::dbListFields(con, "published_cells")
  expect_equal(nrow(missing_column_homes(columns)), 0)
  columns$students <- character()
  expect_equal(nrow(missing_column_homes(columns)), 5)
})

test_that("comment_catalog writes the dictionary's descriptions as comments", {
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con))
  DBI::dbExecute(con, "create view boards as select 'B1' as board_number")
  dictionary <- tibble(
    name = "boards", kind = "view", description = c("One row per board.", NA),
    column_name = c(NA, "board_number"), column_description = c(NA, "The board's number.")
  )
  comment_catalog(con, dictionary)
  expect_equal(DBI::dbGetQuery(con, "select comment from duckdb_views() where view_name = 'boards'")$comment, "One row per board.")
  expect_equal(
    DBI::dbGetQuery(con, "select comment from duckdb_columns() where table_name = 'boards'")$comment,
    "The board's number."
  )
})

test_that("a derived table's column takes the wording of the table it reads, and the pattern columns are worded from their base", {
  dict <- tibble(
    table = c("published_cells", "boards", "boards", "results", "results", "results"),
    column = c("board_name", "board_name", "schools", "percent", "board_percent", "percent_na_reason"),
    description = c("Name of the board.", NA, "Schools of the board.", "Percent.", NA, "An audit table's words.")
  )
  out <- inherit_descriptions(dict, "boards")
  expect_equal(out$description[2:3], c("Name of the board.", "Schools of the board."))
  expect_match(out$description[5], "^percent of the board the school belongs to")
  expect_equal(out$description[6], "Why percent is empty; none when it has a value.")
})

test_that("locate_areas finds the one area each school is in", {
  skip_if_not_installed("sf")
  square <- sf::st_polygon(list(rbind(c(-80, 43), c(-79, 43), c(-79, 44), c(-80, 44), c(-80, 43))))
  areas <- sf::st_sf(DAUID = "35200001", geometry = sf::st_sfc(square, crs = 4326))
  schools <- tibble(school_number = c("000001", "000002", "000003"), latitude = c(43.5, 45, NA), longitude = c(-79.5, -79.5, NA))
  found <- locate_areas(schools, areas)
  expect_equal(found$school_number, c("000001", "000002"))
  expect_equal(found$n_areas, c(1L, 0L))
  expect_equal(found$da_uid, c("35200001", NA))
})

test_that("a lake written once opens again read-only, in a folder whose name has an apostrophe", {
  skip_on_cran() # installs the ducklake extension from the network
  dir <- file.path(withr::local_tempdir(), "o'brien")
  dir.create(dir)
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con))
  attach_lake(con, dir, read_only = FALSE)
  DBI::dbExecute(con, "create table eqao.boards as select 'B1' as board_number")
  DBI::dbExecute(con, "detach eqao")
  lake <- open_lake(dir)
  withr::defer(DBI::dbDisconnect(lake))
  expect_equal(DBI::dbGetQuery(lake, "select * from boards")$board_number, "B1")
  expect_error(DBI::dbExecute(lake, "create table more as select 1"))
})
