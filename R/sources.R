#' @rdname OnSchools-internal
#' @export
# Compares the source files under `root` with the manifest (inst/manifest/sources.yaml): one row per file, its status `ok`, `missing`
# or `different`. `folders` limits the check to those folders of the manifest (each build stage checks its own). With `stop = TRUE`
# (the build) any file that is not `ok` stops with the list.
check_downloads <- function(root, manifest = system.file("manifest", "sources.yaml", package = "OnSchools", mustWork = TRUE),
                            stop = TRUE, folders = NULL) {
  rlang::check_installed("yaml", "to read the manifest of the source files")
  rlang::check_installed("digest", "to check the source files")
  expected <- yaml::read_yaml(manifest)$sources |>
    map(\(group) tibble(folder = group$folder, file = map_chr(group$files, "file"), sha512 = map_chr(group$files, "sha512"))) |>
    list_rbind()
  if (!is.null(folders)) {
    unknown <- setdiff(folders, expected$folder)
    if (length(unknown) > 0) {
      stop("no folder ", str_c(unknown, collapse = ", "), " in the manifest ", manifest, call. = FALSE)
    }
    expected <- filter(expected, .data$folder %in% folders)
  }
  checked <- expected |>
    mutate(
      path = file.path(root, .data$folder, .data$file),
      status = map2_chr(.data$path, .data$sha512, file_status)
    ) |>
    select("folder", "file", "status")
  problems <- filter(checked, .data$status != "ok")
  if (stop && nrow(problems) > 0) {
    stop(
      nrow(problems), " source file(s) missing or different from the manifest: ",
      str_c(problems$folder, "/", problems$file, " (", problems$status, ")", collapse = ", "),
      call. = FALSE
    )
  }
  checked
}

file_status <- function(path, sha512) {
  if (!file.exists(path)) {
    return("missing")
  }
  if (digest::digest(file = path, algo = "sha512") == sha512) "ok" else "different"
}
