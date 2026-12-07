# The tidy tables' names and keys, and the dictionary of their columns (dictionary_for(), inherit_descriptions(), question_texts(),
# describe_tables()). _02_tidy.qmd builds the tables with dbplyr from these, so the build and the dictionary cannot disagree.

# ---- names, keys and column order ----------------------------------------------------------------

# What a key column holds where it does not apply to the row. Key columns are never NA, so that joins on them
# behave the same in R, Arrow and DuckDB.
#' @rdname OnSchools-internal
#' @export
NONE <- "none"
#' @rdname OnSchools-internal
#' @export
# The value columns of `published_cells`, named as in the spec's `stats`. Each has a `<name>_na_reason` column, and
# exactly one of the two is NA on every row.
NUMBER_VALUES <- c(
  "count",
  "percent",
  "avg_pct_correct",
  "median_pct_correct",
  "min_pct_correct",
  "max_pct_correct"
)
#' @rdname OnSchools-internal
#' @export
RESULTS_KEY <- c(
  "school_year",
  "release",
  "assessment",
  "product",
  "org_level",
  "org_id",
  "board_number",
  "school_number",
  "school_level",
  "language",
  "grade",
  "eligibility",
  "administration",
  "subject",
  "reporting_window",
  "indicator",
  "subgroup",
  "from_category",
  "category"
)
# The student tables, and the key of each (rows are unique on it within a school year).
STUDENT_TABLE_KEYS <- list(
  students = c("school_year", "attempt_id"),
  student_other_attempts = c(
    "school_year",
    "attempt_id",
    "subject",
    "result_grade"
  ),
  student_cohort_records = c("school_year", "attempt_id"),
  student_results = c("school_year", "attempt_id", "subject", "result_grade"),
  student_prior_grade_results = c(
    "school_year",
    "attempt_id",
    "subject",
    "result_grade"
  ),
  student_cohort_results = c(
    "school_year",
    "attempt_id",
    "subject",
    "result_grade",
    "is_prior_grade"
  ),
  student_answers = c("school_year", "attempt_id", "question"),
  student_missing_reasons = c("school_year", "attempt_id", "column_name")
)

# The analysis tables (R/analysis.R): one query over published_cells each. A row is an organisation (any level: org_level is
# a column), year, assessment, eligibility, administration and language, then the table's own columns.
ANALYSIS_ORG_KEY <- c(
  "school_year",
  "release",
  "assessment",
  "eligibility",
  "administration",
  "language",
  "org_level",
  "board_number",
  "school_number"
)
ANALYSIS_TABLE_KEYS <- list(
  results = c(ANALYSIS_ORG_KEY, "subject"),
  results_by_group = c(ANALYSIS_ORG_KEY, "subject", "subgroup"),
  levels = c(ANALYSIS_ORG_KEY, "subject", "outcome"),
  levels_by_group = c(ANALYSIS_ORG_KEY, "subject", "subgroup", "outcome"),
  participation = c(ANALYSIS_ORG_KEY, "subject", "status"),
  assessment_totals = ANALYSIS_ORG_KEY,
  profile = c(ANALYSIS_ORG_KEY, "subject", "characteristic", "category"),
  questionnaire = c(
    ANALYSIS_ORG_KEY,
    "respondent",
    "subject",
    "grade_taught",
    "respondent_school_level",
    "question",
    "response"
  ),
  questionnaire_by_group = c(
    ANALYSIS_ORG_KEY,
    "respondent",
    "subject",
    "grade_taught",
    "respondent_school_level",
    "question",
    "subgroup",
    "response"
  ),
  strands = c(ANALYSIS_ORG_KEY, "subject", "strand"),
  strands_by_group = c(
    ANALYSIS_ORG_KEY,
    "subject",
    "strand",
    "group_type",
    "subgroup"
  ),
  cohorts = c(ANALYSIS_ORG_KEY, "cohort", "subject"),
  cohort_results = c(ANALYSIS_ORG_KEY, "cohort", "subject", "prior_standard"),
  cohort_transitions = c(
    ANALYSIS_ORG_KEY,
    "cohort",
    "subject",
    "from_outcome",
    "to_outcome"
  )
)
#' @rdname OnSchools-internal
#' @export
# The tables of the schema `audit`: the build's copy of the source files' contents, which proves that no value was lost. Analysts read the
# tables of `main`, and a release leaves these out.
AUDIT_TABLES <- c(
  "published_cells",
  "published_numbers",
  "source_files",
  "coverage",
  "label_codes",
  "source_dictionary"
)
#' @rdname OnSchools-internal
#' @export
# The key of each table: its rows are unique on it and written sorted by it, so a re-run gives the same bytes.
TABLE_KEYS <- c(
  list(
    source_files = c("school_year", "file_name"),
    source_dictionary = c("school_year", "file_id", "source_column"),
    label_codes = c("school_year", "label_set", "code"),
    published_cells = RESULTS_KEY,
    published_numbers = c(RESULTS_KEY, "stat"),
    schools = c("school_year", "board_number", "school_number"),
    boards = c("school_year", "board_number"),
    coverage = c("school_year", "assessment", "product", "release")
  ),
  ANALYSIS_TABLE_KEYS,
  STUDENT_TABLE_KEYS
)
#' @rdname OnSchools-internal
#' @export
# One row per table and column with its description and the table's (NA when no spec describes it).
# `columns`: named list, table -> column names.
dictionary_for <- function(specs, columns) {
  specs <- specs[order(map_chr(specs, \(spec) spec$school_year %||% ""))]
  # one entry per spec and table, oldest spec first
  entries <- specs |>
    map(\(spec) {
      imap(spec$dictionary, \(entry, table) {
        list(
          table = table,
          description = entry$description,
          columns = entry$columns
        )
      })
    }) |>
    list_flatten()
  imap(columns, \(cols, table) {
    of_table <- keep(entries, \(entry) entry$table == table)
    table_description <- of_table |> map("description") |> compact() |> last()
    # a later spec's description of a column replaces an earlier one
    described <- of_table |>
      map("columns") |>
      reduce(
        \(older, newer) c(older[setdiff(names(older), names(newer))], newer),
        .init = list()
      )
    tibble(
      table = table,
      table_description = table_description %||% NA_character_,
      column = cols,
      description = map_chr(cols, \(column) {
        described[[column]] %||% NA_character_
      })
    )
  }) |>
    list_rbind()
}
#' @rdname OnSchools-internal
#' @export
# The tables whose column wording is another table's before any other: the student records are described once, as `students`.
WORDING_FROM <- list(
  student_results = "students",
  student_other_attempts = c("students", "student_results"),
  student_cohort_records = "students"
)
#' @rdname OnSchools-internal
#' @export
# The tables made from other tables (DERIVED_TABLES) name the columns they add in the spec. The columns they take from another table
# have no entry of their own. They get the wording of the tables they read (`needs`).
# If that gives none, they get the wording of published_cells, students and student_results, in that order.
# After those, they get the wording of the other tables in alphabetical order.
inherit_descriptions <- function(dict, derived) {
  main <- c(
    "published_cells",
    "students",
    "student_results"
  )
  wording <- \(table) {
    first <- unique(c(
      DERIVED_TABLES[[table]]$needs,
      WORDING_FROM[[table]],
      main
    ))
    dict |>
      filter(
        !table %in%
          c(names(ANALYSIS_TABLE_KEYS), setdiff(derived, names(WORDING_FROM))),
        !is.na(description)
      ) |>
      arrange(match(table, first, nomatch = length(first) + 1L), table) |>
      distinct(column, .keep_all = TRUE) |>
      select(column, description) |>
      deframe()
  }
  words <- map(set_names(derived), wording)
  dict |>
    mutate(
      description = if_else(
        table %in% derived & is.na(description),
        map2_chr(table, column, \(t, c) {
          unname(words[[t]][c]) %||% NA_character_
        }),
        description
      )
    ) |>
    # the reason columns of the analysis tables get the one short line, whatever an audit table says of the same name
    mutate(
      description = if_else(
        table %in% names(ANALYSIS_TABLE_KEYS) & str_detect(column, "_na_reason$"),
        NA_character_,
        description
      )
    ) |>
    mutate(description = generated_wording(column, description), .by = table)
}

# The columns every analysis table has in the same pattern are worded from the column they copy or explain, in one short line each:
# `<x>_na_reason` says why <x> is empty, and the reasons are explained once, on the dictionary's page
# "Before you compare" (and listed per column in the dictionary's column_values). `board_<x>`, `province_<x>` and `all_students_<x>` are
# the figure <x> of the organisation above the row or of everyone.
COMPARED_WITH <- c(
  board = "the board the school belongs to",
  province = "the province, in the row's language",
  all_students = "all students of the same organisation (the row of the table without groups that this row is a part of)"
)
generated_wording <- function(column, description) {
  known <- set_names(description, column)
  from_pattern <- \(col) {
    reason <- str_detect(col, "_na_reason$")
    base <- str_remove(col, "_na_reason$")
    prefix <- str_extract(base, "^(board|province|all_students)_")
    value <- str_remove(base, "^(board|province|all_students)_")
    case_when(
      reason ~ str_c("Why ", base, " is empty; none when it has a value."),
      !is.na(prefix) & !is.na(known[value]) ~ str_c(
        value,
        " of ",
        unname(COMPARED_WITH[str_remove(prefix, "_$")]),
        ", beside the row to compare with. Empty where that figure is empty or does not apply (a board row has no board figure)."
      ),
      .default = NA_character_
    )
  }
  if_else(is.na(description), from_pattern(column), description)
}
#' @rdname OnSchools-internal
#' @export
# The wording of each questionnaire question, from EQAO's text of its source columns in `source_dictionary`: EQAO writes "<statistic>,
# <question>, <answer>" ("Number of fully participating students in Reading, I am able to use the Internet at home ..., Almost never").
# Within a file, the question is what its answers' texts share, without the statistic before the first comma and the answer after the last.
# `source_dictionary`: a data frame, one row per school year, assessment and question. Where files word a question differently, the function
# keeps the wording that most files use.
question_texts <- function(source_dictionary) {
  common_prefix <- \(x) {
    # summarise() also calls it once with no rows
    if (length(x) == 0L) {
      return(character())
    }
    chars <- str_split(x, "")
    n <- min(lengths(chars))
    differs <- map_lgl(seq_len(n), \(i) n_distinct(map_chr(chars, i)) > 1L)
    str_sub(x[[1]], 1L, if (any(differs)) which(differs)[[1]] - 1L else n)
  }
  source_dictionary |>
    filter(
      product %in% c("student_questionnaire", "questionnaire"),
      role == "value",
      subgroup %in% c("all", NONE),
      !is.na(eqao_text),
      str_count(eqao_text, ", ") >= 2L
    ) |>
    distinct(school_year, assessment, file_id, indicator, eqao_text) |>
    mutate(eqao_text = str_remove(eqao_text, "^[^,]+, ")) |>
    summarise(
      question_text = str_remove(common_prefix(eqao_text), ",[^,]*$"),
      .by = c(school_year, assessment, file_id, indicator)
    ) |>
    filter(question_text != "") |>
    count(school_year, assessment, question = indicator, question_text) |>
    slice_max(n, n = 1L, with_ties = FALSE, by = c(school_year, assessment, question)) |>
    select(-n)
}

#' @rdname OnSchools-internal
#' @export
# The dictionary rows of written tables (one per table, then one per column), from their descriptions: `table_docs` a named vector by table,
# `column_docs` a named vector by column name or a list of them by table. `schema`: the attached database they are in, if not the default.
describe_tables <- function(con, table_docs, column_docs, schema = NULL) {
  prefix <- if (is.null(schema)) "" else str_c(schema, ".")
  map(names(table_docs), \(t) {
    cols <- DBI::dbGetQuery(con, str_c("describe ", prefix, t))
    docs <- if (is.list(column_docs)) column_docs[[t]] else column_docs
    bind_rows(
      tibble(name = t, kind = "table", description = table_docs[[t]], column_position = NA_integer_, column_name = NA_character_,
             column_type = NA_character_, column_description = NA_character_),
      tibble(name = t, kind = "table", description = NA_character_, column_position = seq_len(nrow(cols)), column_name = cols$column_name,
             column_type = cols$column_type, column_description = unname(docs[cols$column_name]))
    )
  }) |>
    list_rbind()
}
