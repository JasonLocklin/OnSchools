#' @rdname OnSchools-internal
#' @export
# EQAO's CamelCase stem of a question or measure as a snake_case indicator name: a word starts at each capital after a lower-case
# letter or digit, and after an acronym. Underscores stay, and the questionnaire's `SQRespondents_<theme>` becomes `respondents_<theme>`.
# ("Interest_MathFavourite" -> "interest_math_favourite", "SQRespondents_ConfidenceMath" -> "respondents_confidence_math")
indicator_name <- function(stem) {
  stem |>
    str_replace_all("([a-z0-9])([A-Z])", "\\1_\\2") |>
    str_replace_all("([A-Z]+)([A-Z][a-z])", "\\1_\\2") |>
    str_to_lower() |>
    str_replace("^sq_respondents", "respondents")
}

#' @rdname OnSchools-internal
#' @export
# The year-independent definitions (inst/spec/tidy.yaml): the tables' and columns' descriptions, the analysis tables, the codes EQAO
# writes in place of a number. It is a spec of its own, with no school year, and dictionary_for() takes it in a list.
tidy_spec <- function(path = system.file("spec", "tidy.yaml", package = "OnSchools", mustWork = TRUE)) {
  rlang::check_installed("yaml", "to read the spec")
  yaml::read_yaml(path)
}
