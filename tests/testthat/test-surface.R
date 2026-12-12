# The public surface: a change here is a change for every user and needs a reason.
test_that("the exported functions and their arguments", {
  exported <- sort(getNamespaceExports("OnSchools"))
  functions <- exported[vapply(exported, \(name) is.function(getExportedValue("OnSchools", name)), logical(1))]
  arguments <- \(name) paste(names(formals(getExportedValue("OnSchools", name))), collapse = ", ")
  expect_snapshot(for (name in functions) cat(name, "(", arguments(name), ")\n"))
  expect_snapshot(cat(setdiff(exported, functions), sep = "\n"))
})

test_that("the sample's tables, columns and types", {
  con <- suppressMessages(onschools_connect(sample = TRUE))
  withr::defer(DBI::dbDisconnect(con))
  manifest <- read_manifest(file.path(sample_path(), "manifest.json"))
  for (entry in manifest$tables) {
    columns <- onschools_describe(con, entry$table)
    expect_snapshot(cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type, collapse = "\n "), "\n"))
  }
})
