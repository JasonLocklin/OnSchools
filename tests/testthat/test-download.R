# The network is replaced by copies from a folder laid out as GitHub lays out releases: the version's files under download/<version>,
# and the latest's under latest/download. Returns the version's folder.
local_server <- function(env = parent.frame()) {
  r <- local_release(env)
  base <- file.path(r$dir, "served")
  served <- file.path(base, "download", "2026-01-01")
  write_release(r$con, served, c("results", "boards"), "2026-01-01")
  dir.create(file.path(base, "latest"))
  file.copy(served, file.path(base, "latest"), recursive = TRUE)
  file.rename(file.path(base, "latest", "2026-01-01"), file.path(base, "latest", "download"))
  withr::local_envvar(ONSCHOOLS_CACHE_PATH = file.path(r$dir, "cache"), .local_envir = env)
  withr::local_options(onschools.base_url = base, .local_envir = env)
  served
}

test_that("a release is downloaded, checked and connected", {
  local_server()
  local_mocked_bindings(fetch_file = \(url, destination) file.copy(url, destination, overwrite = TRUE))
  folder <- suppressMessages(onschools_download(ask = FALSE))
  expect_equal(basename(folder), "2026-01-01")
  expect_equal(onschools_cache()$version, "2026-01-01")
  expect_message(onschools_download(ask = FALSE), "already")
  con <- suppressMessages(onschools_connect())
  withr::defer(DBI::dbDisconnect(con))
  expect_equal(attr(con, "onschools_version"), "2026-01-01")
  expect_equal(onschools_tables(con)$table, c("boards", "results"))
})

test_that("a file that differs from the manifest keeps nothing", {
  local_server()
  local_mocked_bindings(fetch_file = \(url, destination) {
    file.copy(url, destination, overwrite = TRUE)
    if (basename(url) == "boards.parquet") cat("x", file = destination, append = TRUE)
    TRUE
  })
  expect_message(onschools_download(ask = FALSE), "did not download whole")
  expect_equal(nrow(onschools_cache()), 0)
})

test_that("an unreachable release returns NULL with a message", {
  local_server()
  local_mocked_bindings(fetch_file = \(url, destination) FALSE)
  expect_message(result <- onschools_download(ask = FALSE), "could not be reached")
  expect_null(result)
})

test_that("a release is removed only by name", {
  local_server()
  local_mocked_bindings(fetch_file = \(url, destination) file.copy(url, destination, overwrite = TRUE))
  suppressMessages(onschools_download(ask = FALSE))
  expect_error(onschools_remove("1999-01-01"), "not in the cache")
  onschools_remove("2026-01-01")
  expect_equal(nrow(onschools_cache()), 0)
})

test_that("a version is downloaded from its own tag, and every file of the latest from the latest's tag", {
  local_server()
  fetched <- character()
  local_mocked_bindings(fetch_file = \(url, destination) {
    fetched <<- c(fetched, url)
    file.copy(url, destination, overwrite = TRUE)
  })
  suppressMessages(onschools_download(ask = FALSE))
  expect_match(fetched[1], "/latest/download/manifest.json$")
  expect_true(all(str_detect(fetched[-1], "/download/2026-01-01/")))
  onschools_remove("2026-01-01")
  fetched <- character()
  folder <- suppressMessages(onschools_download("2026-01-01", ask = FALSE))
  expect_equal(basename(folder), "2026-01-01")
  expect_true(all(str_detect(fetched, "/download/2026-01-01/")))
  con <- suppressMessages(onschools_connect(version = "2026-01-01"))
  withr::defer(DBI::dbDisconnect(con))
  expect_equal(attr(con, "onschools_version"), "2026-01-01")
  expect_error(onschools_connect(version = "2025-01-01"), "not in the cache")
})

test_that("a version that is neither latest nor a date stops, and one that is not published downloads nothing", {
  local_server()
  local_mocked_bindings(fetch_file = \(url, destination) file.copy(url, destination, overwrite = TRUE))
  expect_error(onschools_download("../x", ask = FALSE), "latest")
  expect_error(onschools_download(c("2026-01-01", "2026-01-02"), ask = FALSE), "latest")
  expect_message(result <- onschools_download("2025-01-01", ask = FALSE), "could not be reached")
  expect_null(result)
})

test_that("the GitHub release's addresses, and a mirror's", {
  withr::local_options(onschools.base_url = NULL)
  expect_equal(release_url("manifest.json"), "https://github.com/JasonLocklin/OnSchools/releases/latest/download/manifest.json")
  expect_equal(
    release_url("results.parquet", "2026-12-13"),
    "https://github.com/JasonLocklin/OnSchools/releases/download/2026-12-13/results.parquet"
  )
  withr::local_options(onschools.base_url = "https://example.org/onschools")
  expect_equal(release_url("results.parquet", "2026-12-13"), "https://example.org/onschools/download/2026-12-13/results.parquet")
})

# Rewrites the served manifest with `change` applied.
change_manifest <- function(served, change) {
  manifest <- read_manifest(file.path(served, "manifest.json"))
  write_manifest(change(manifest), served)
}

test_that("a manifest whose version is not a date downloads nothing", {
  served <- local_server()
  change_manifest(served, \(m) `$<-`(m, "version", "../escape"))
  local_mocked_bindings(fetch_file = \(url, destination) file.copy(url, destination, overwrite = TRUE))
  expect_message(result <- onschools_download("2026-01-01", ask = FALSE), "not valid")
  expect_null(result)
})

test_that("a manifest of another version than the one asked for downloads nothing", {
  served <- local_server()
  change_manifest(served, \(m) `$<-`(m, "version", "2026-02-02"))
  local_mocked_bindings(fetch_file = \(url, destination) file.copy(url, destination, overwrite = TRUE))
  expect_message(result <- onschools_download("2026-01-01", ask = FALSE), "not valid")
  expect_null(result)
})

test_that("a manifest whose file name is a path downloads nothing", {
  served <- local_server()
  change_manifest(served, \(m) {
    m$tables[[1]]$file <- "../../escape.parquet"
    m
  })
  local_mocked_bindings(fetch_file = \(url, destination) file.copy(url, destination, overwrite = TRUE))
  expect_message(result <- onschools_download("2026-01-01", ask = FALSE), "not valid")
  expect_null(result)
})

test_that("a manifest that is not a JSON object downloads nothing", {
  served <- local_server()
  writeLines(c("[1, 2]"), file.path(served, "manifest.json"))
  local_mocked_bindings(fetch_file = \(url, destination) file.copy(url, destination, overwrite = TRUE))
  expect_message(result <- onschools_download("2026-01-01", ask = FALSE), "not valid")
  writeLines(c("not json"), file.path(served, "manifest.json"))
  expect_message(result <- onschools_download("2026-01-01", ask = FALSE), "not valid")
  expect_null(result)
})

test_that("a file that cannot be fetched gives FALSE and no warning", {
  expect_no_warning(fetched <- fetch_file("file:///no/such/file", withr::local_tempfile()))
  expect_false(fetched)
})
