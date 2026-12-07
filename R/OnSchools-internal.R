#' Functions and constants for building the datasets
#'
#' The building blocks of the dataset's build: the queries that make the analysis tables from the published cells, the checks that
#' their numbers add up, the findings a build reports, and the descriptions of the tables. Packages that build related datasets use
#' them too. Analysts do not need them.
#'
#' @return Each function returns a value for the build: SQL text, a table (a tibble or a lazy table), a list, or `NULL` invisibly after
#'   it writes to a database. The constants are character vectors and lists.
#' @examples
#' sql_text("O'Neil")
#' sql_name("school year")
#' @name OnSchools-internal
#' @keywords internal
NULL
