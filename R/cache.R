#' Where the downloaded data is kept
#'
#' The folder that holds the downloaded releases. It is, in this order: the environment variable `ONSCHOOLS_CACHE_PATH`, the option
#' `onschools.cache_path`, or the user's data folder for the package ([tools::R_user_dir()]).
#'
#' @return The path of the folder, as a string. The folder may not exist yet.
#' @export
#' @examples
#' onschools_cache_path()
onschools_cache_path <- function() {
  from_env <- Sys.getenv("ONSCHOOLS_CACHE_PATH")
  if (nzchar(from_env)) {
    return(from_env)
  }
  getOption("onschools.cache_path", tools::R_user_dir("OnSchools", "data"))
}

#' The releases in the cache
#'
#' Lists the releases downloaded into [onschools_cache_path()]. [onschools_connect()] uses the latest.
#'
#' @return A tibble with one row per release: its version, folder, size in megabytes and whether it is the one in use.
#' @export
#' @examples
#' onschools_cache()
onschools_cache <- function() {
  versions <- cached_versions()
  folders <- file.path(onschools_cache_path(), versions)
  tibble(
    version = versions,
    folder = folders,
    size_mb = map_dbl(folders, \(folder) round(sum(file.size(list.files(folder, full.names = TRUE))) / 1e6, 1)),
    in_use = versions == suppressWarnings(max(versions))
  )
}

#' Remove a release from the cache
#'
#' @param version The version to remove, as [onschools_cache()] lists it.
#' @return The removed folder, invisibly.
#' @export
#' @examples
#' # A release in a temporary cache, removed
#' withr::with_envvar(c(ONSCHOOLS_CACHE_PATH = tempfile()), {
#'   dir.create(file.path(onschools_cache_path(), "2026-01-01"), recursive = TRUE)
#'   file.create(file.path(onschools_cache_path(), "2026-01-01", "manifest.json"))
#'   onschools_remove("2026-01-01")
#'   onschools_cache()
#' })
onschools_remove <- function(version) {
  if (!version %in% cached_versions()) stop("Release ", version, " is not in the cache. See onschools_cache().", call. = FALSE)
  folder <- file.path(onschools_cache_path(), version)
  unlink(folder, recursive = TRUE)
  invisible(folder)
}

# The versions downloaded whole: each a folder with its manifest.
cached_versions <- function() {
  folders <- list.dirs(onschools_cache_path(), full.names = FALSE, recursive = FALSE)
  sort(folders[file.exists(file.path(onschools_cache_path(), folders, "manifest.json"))])
}
