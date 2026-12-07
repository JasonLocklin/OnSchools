#' @rdname OnSchools-internal
#' @export
# The findings of one check: one per row of `bad`, none when it has no row. `bad`: the offending rows (a local or lazy table), or a
# count (the column `n`, where 0 means no row). `where` and `message` are glue templates over its columns: "{n} row(s) have no org_id".
flag <- function(check, bad, where, message, severity = "error") {
  bad <- if (is.numeric(bad)) {
    tibble::tibble(n = bad[bad > 0])
  } else {
    dplyr::collect(bad)
  }
  if (!nrow(bad)) {
    return(no_findings())
  }
  finding(
    severity,
    check,
    as.character(stringr::str_glue_data(bad, where)),
    as.character(stringr::str_glue_data(bad, message))
  )
}
