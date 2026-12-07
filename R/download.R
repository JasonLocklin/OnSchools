#' Download the data
#'
#' Downloads a release of the data (about 45 MB of parquet files) into the cache folder, [onschools_cache_path()], in a folder
#' named by the release's version. The function checks every file against the release's manifest, and it does not keep a release
#' with a missing or different file. In an interactive session the function asks before it writes anything.
#'
#' The files come from the release's tag on GitHub. Set the option `onschools.base_url` to download from a mirror laid out the same
#' way: `<base_url>/download/<version>/<file>` for a version, and `<base_url>/latest/download/<file>` for the latest.
#'
#' @param version The release to download: `"latest"`, or a version as a date (`"2026-12-13"`). A script that names its version
#'   gets the same data every time it runs.
#' @param ask Ask before downloading. `TRUE` in an interactive session.
#' @return The folder of the downloaded release, invisibly, or `NULL` with a message when the release cannot be reached.
#' @export
#' @examplesIf interactive()
#' onschools_download()
onschools_download <- function(version = "latest", ask = interactive()) {
  if (!is_version(version) && !identical(version, "latest")) {
    stop("version is \"latest\" or a date such as \"2026-12-13\".", call. = FALSE)
  }
  manifest_file <- tempfile(fileext = ".json")
  manifest <- fetch_manifest(version, manifest_file)
  if (is.null(manifest)) {
    return(invisible(NULL))
  }
  target <- file.path(onschools_cache_path(), manifest$version)
  if (dir.exists(target)) {
    message("Release ", manifest$version, " is already in ", target, ".")
    return(invisible(target))
  }
  if (ask && !isTRUE(utils::askYesNo(str_c("Download release ", manifest$version, " into ", target, "?")))) {
    return(invisible(NULL))
  }
  message("Downloading release ", manifest$version, ". ", manifest$attribution)
  download_release(manifest, manifest_file, target)
}

# Fetches the manifest of `version` into `file` and returns it, or NULL with a message when it cannot be reached or is not valid.
fetch_manifest <- function(version, file) {
  if (!fetch_file(release_url("manifest.json", version), file)) {
    message("The data release could not be reached. Check the internet connection and the version, and try again.")
    return(NULL)
  }
  manifest <- tryCatch(read_manifest(file), error = \(e) NULL)
  if (!manifest_valid(manifest, version)) {
    message("The release's manifest is not valid. Nothing was downloaded.")
    return(NULL)
  }
  manifest
}

# The version names a folder of the cache: a date, never a path, and the one asked for; and each file's name is a table's, as
# onschools_connect() reads them.
manifest_valid <- function(manifest, version) {
  if (!is.list(manifest) || !is.list(manifest$tables) || !is_version(manifest$version)) {
    return(FALSE)
  }
  file_name_valid <- \(entry) is.list(entry) && isTRUE(str_detect(entry$file, "^[a-z][a-z0-9_]*\\.parquet$"))
  (version == "latest" || manifest$version == version) && all(map_lgl(manifest$tables, file_name_valid))
}

is_version <- function(version) {
  is.character(version) && length(version) == 1 && isTRUE(str_detect(version, "^\\d{4}-\\d{2}-\\d{2}$"))
}

download_release <- function(manifest, manifest_file, target) {
  partial <- str_c(target, ".partial")
  dir.create(partial, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(partial, recursive = TRUE))
  for (entry in manifest$tables) {
    file <- file.path(partial, entry$file)
    # every file from the version's own tag, so that a release published meanwhile cannot mix with this one
    fetched <- fetch_file(release_url(entry$file, manifest$version), file)
    if (!fetched || !isTRUE(unname(tools::sha256sum(file)) == entry$sha256)) {
      message("The file ", entry$file, " did not download whole. Nothing was kept; try again later.")
      return(invisible(NULL))
    }
  }
  if (!file.copy(manifest_file, file.path(partial, "manifest.json")) || !file.rename(partial, target)) {
    message("The release could not be written into ", dirname(target), ". Nothing was kept.")
    return(invisible(NULL))
  }
  invisible(target)
}

# The address of a file of a release: GitHub's, or the option onschools.base_url's (a mirror laid out as GitHub lays out releases, or a
# test's folder). A version's files are under its tag; "latest" is the newest release.
release_url <- function(file, version = "latest") {
  base <- getOption("onschools.base_url", "https://github.com/JasonLocklin/OnSchools/releases")
  if (identical(version, "latest")) {
    str_c(base, "/latest/download/", file)
  } else {
    str_c(base, "/download/", version, "/", file)
  }
}

# Fetches one file, or returns FALSE when it cannot. It is the only function that reaches the network, and tests replace it.
fetch_file <- function(url, destination) {
  user_agent <- str_c("OnSchools/", as.character(utils::packageVersion("OnSchools")), " R/", as.character(getRversion()))
  # R's default timeout (60 s) is too short for the larger tables on a slow connection: questionnaire.parquet (about 29 MB) needs
  # about 4 Mbps to arrive in a minute. An hour is the limit; a higher timeout already set is kept.
  withr::local_options(HTTPUserAgent = user_agent, timeout = max(3600, getOption("timeout")))
  ok <- tryCatch(utils::download.file(url, destination, mode = "wb", quiet = TRUE) == 0, error = \(e) FALSE, warning = \(w) FALSE)
  isTRUE(ok)
}
