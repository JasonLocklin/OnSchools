test_that("findings are a table with one row per place", {
  expect_equal(nrow(no_findings()), 0)
  found <- finding("error", "keys", c("results", "levels"), "a key repeats")
  expect_equal(found$where, c("results", "levels"))
  expect_equal(unique(found$severity), "error")
  expect_equal(nrow(flag("keys", 0, "results", "{n} keys repeat")), 0)
  expect_equal(flag("keys", 2, "results", "{n} keys repeat")$message, "2 keys repeat")
})

test_that("decode_text reads UTF-8, UTF-8 with a byte-order mark and Windows-1252, and refuses UTF-16", {
  expect_equal(decode_text(charToRaw("école"))$encoding, "utf-8")
  expect_equal(decode_text(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw("a")))$text, "a")
  latin <- decode_text(as.raw(0xe9))
  expect_equal(latin, list(text = "é", encoding = "cp1252"))
  expect_error(decode_text(as.raw(c(0xff, 0xfe, 0x61, 0x00))), "UTF-16")
  expect_error(decode_text(as.raw(c(0x61, 0x00))), "NUL bytes")
  for (byte in c(0x81, 0x8d, 0x8f, 0x90, 0x9d)) {
    expect_error(decode_text(as.raw(byte)), "neither UTF-8 nor Windows-1252")
  }
})

test_that("names and text are quoted for SQL", {
  expect_equal(sql_text("O'Neil"), "'O''Neil'")
  expect_equal(sql_text(c("a'b", NA)), c("'a''b'", "null"))
  expect_equal(sql_name('a"b'), '"a""b"')
  expect_equal(kv_metadata(c(a = "x'y", b = NA)), "{'a': 'x''y', 'b': ''}")
  expect_equal(indicator_name("MetStandardPct"), "met_standard_pct")
})

test_that("every derived table has its SQL and every analysis table a description", {
  tables <- unique(c("published_cells", names(DERIVED_TABLES), unlist(map(DERIVED_TABLES, "needs"))))
  lookup <- as.list(set_names(tables))
  for (table in names(DERIVED_TABLES)) {
    expect_true(nzchar(derived_sql(table, lookup)), label = table)
  }
  dictionary <- dictionary_for(list(tidy_spec()), list(published_cells = c("school_year", "school_number")))
  expect_false(anyNA(dictionary$table_description))
  expect_false(anyNA(dictionary$description))
})

test_that("tidy.yaml has only the keys the code reads, and its tables and columns are snake_case", {
  spec <- tidy_spec()
  expect_in(names(spec), c(
    "stats", "default_stats", "subgroups", "rollup_categories", "result_tokens", "no_value_labels", "dictionary", "analysis_tables"
  ))
  tables <- c(spec$dictionary, spec$analysis_tables)
  expect_in(unique(unlist(map(tables, names))), c("description", "columns"))
  found <- c(names(tables), unlist(map(tables, \(t) names(t$columns)), use.names = FALSE))
  expect_equal(found[!str_detect(found, "^[a-z][a-z0-9]*(_[a-z0-9]+)*$")], character())
})

test_that("parse_text keeps every cell as written and drops only the blank lines at the end", {
  data <- parse_text("a,a,b\nNA, x ,\n\n1,2,3\n\n\n")
  expect_equal(names(data), c("a", "a", "b"))
  expect_equal(nrow(data), 3)
  expect_equal(data[[1]], c("NA", "", "1"))
  expect_equal(data[[2]], c(" x ", "", "2"))
})

test_that("question_texts returns no row, not an error, when no column is a question", {
  d <- tibble::tibble(
    school_year = "2025-2026", assessment = "G10", file_id = "g10_sq", product = "student_questionnaire", role = "id",
    subgroup = "all", indicator = "access_computer", eqao_text = "Number of students, Question, Answer"
  )
  expect_equal(nrow(question_texts(d)), 0L)
})

test_that("question_texts keeps what a question's answers share, between the statistic and the answer", {
  d <- tibble::tibble(
    school_year = "2025-2026", assessment = "G10", file_id = "g10_sq", product = "student_questionnaire", role = "value",
    subgroup = "all", indicator = "internet_home",
    eqao_text = str_c("Number of students, I use the Internet at home, ", c("Almost never", "Often"))
  )
  expect_equal(question_texts(d)$question_text, "I use the Internet at home")
})
