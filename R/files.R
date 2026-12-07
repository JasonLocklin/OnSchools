#' @rdname OnSchools-internal
#' @export
# Bytes -> list(text, encoding). The encoding is found from the content, never assumed: a byte-order mark, else valid UTF-8, else
# Windows-1252. A UTF-16 file (its byte-order mark, or the NUL bytes of its ASCII letters) stops with a message that says so: EQAO writes
# none, and R cannot hold a NUL byte in a string.
decode_text <- function(bytes) {
  utf16 <- length(bytes) >= 2 &&
    (all(bytes[1:2] == as.raw(c(0xff, 0xfe))) || all(bytes[1:2] == as.raw(c(0xfe, 0xff))))
  if (utf16) {
    stop(
      "the file is UTF-16 (it starts with a UTF-16 byte-order mark): save it again as a UTF-8 CSV",
      call. = FALSE
    )
  }
  if (any(bytes == as.raw(0))) {
    stop(
      "the file holds NUL bytes, so it is UTF-16 or not a text file: save it again as a UTF-8 CSV",
      call. = FALSE
    )
  }
  bom <- length(bytes) >= 3 && all(bytes[1:3] == as.raw(c(0xef, 0xbb, 0xbf)))
  if (bom) {
    bytes <- bytes[-(1:3)]
  }
  text <- rawToChar(bytes)
  if (validUTF8(text)) {
    return(list(text = text, encoding = if (bom) "utf-8-bom" else "utf-8"))
  }
  # the five bytes Windows-1252 does not define: iconv() refuses them on Linux and macOS, and turns them into control characters on Windows
  undefined <- as.raw(c(0x81, 0x8d, 0x8f, 0x90, 0x9d))
  text <- iconv(text, "CP1252", "UTF-8")
  if (any(bytes %in% undefined) || is.na(text)) {
    stop("bytes are neither UTF-8 nor Windows-1252", call. = FALSE)
  }
  list(text = text, encoding = "cp1252")
}

#' @rdname OnSchools-internal
#' @export
# CSV text -> a tibble of character columns, exactly as written: no type guessing, no NA conversion, no trimming, and repeated header
# names kept (the build resolves or refuses them). Blank lines after the last row (an export's trailing newlines) are not rows. A blank
# line anywhere else is a row.
parse_text <- function(text) {
  readr::read_csv(
    I(str_replace(text, "(\r?\n)+$", "\n")),
    col_types = readr::cols(.default = readr::col_character()),
    na = character(),
    trim_ws = FALSE,
    name_repair = "minimal",
    skip_empty_rows = FALSE,
    progress = FALSE
  )
}
