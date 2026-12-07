#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @import dplyr
#' @import purrr
#' @import stringr
#' @importFrom dbplyr window_order
#' @importFrom rlang .data
#' @importFrom tibble as_tibble
#' @importFrom tibble tibble deframe
#' @importFrom utils head
## usethis namespace: end
NULL

# The columns the dplyr code reads (R CMD check's "no visible binding").
utils::globalVariables(c(
  "assessment", "CDUID", "CSDUID", "CTUID", "DAUID", "PRUID", "base", "base_count", "board_number", "category", "cohort_count",
  "cohort_matched_count", "column",
  "column_description", "column_name", "current", "description", "eligibility", "eqao_text", "exempt", "expected", "file_id",
  "fully_participating_count", "indicator", "kind", "language", "latitude", "longitude", "met_standard_count", "name", "org_level",
  "outcome", "product",
  "question", "question_text", "registered", "release", "reporting_window", "role", "school_number", "school_year", "shown",
  "status", "subgroup", "subject", "tolerance", "total", "withheld"
))
