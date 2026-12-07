#' @rdname OnSchools-internal
#' @export
# Findings: one row per `where` (the arguments are recycled).
finding <- function(severity, check, where, message) {
  tibble(severity = severity, check = check, where = where, message = message)
}
#' @rdname OnSchools-internal
#' @export
no_findings <- function() {
  finding(character(), character(), character(), character())
}
