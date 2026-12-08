# The census geography of the schools: the 2021 dissemination area each school's point lies in, found locally by point in polygon.
# The area's parents (census tract, subdivision, division, province) come from Statistics Canada's geographic attribute file.
# A person downloads both files by hand (inst/manifest/sources.yaml).

#' @rdname OnSchools-internal
#' @export
# Each school with coordinates: the number of areas its point is in (it must be exactly one) and the first one's id. `areas` is an sf table
# with the column `id` (the boundary file's DAUID) in any coordinate system. The schools' latitude and longitude are WGS 84.
locate_areas <- function(schools, areas, id = "DAUID") {
  rlang::check_installed("sf", "to place the schools in census areas")
  points <- schools |>
    dplyr::filter(!is.na(latitude), !is.na(longitude)) |>
    sf::st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |>
    sf::st_transform(sf::st_crs(areas))
  hits <- sf::st_intersects(points, areas)
  tibble::tibble(
    school_number = points$school_number, n_areas = lengths(hits),
    da_uid = vapply(hits, \(h) if (length(h)) as.character(areas[[id]][h[[1]]]) else NA_character_, character(1))
  )
}

#' @rdname OnSchools-internal
#' @export
# The parents of each dissemination area, one row each (the attribute file has a row per dissemination block).
area_parents <- function(attributes) {
  parents <- attributes |>
    dplyr::distinct(da_uid = DAUID, ct_uid = CTUID, csd_uid = CSDUID, cd_uid = CDUID, pr_uid = PRUID)
  dup <- parents$da_uid[duplicated(parents$da_uid)]
  if (length(dup)) stop("dissemination area(s) with two sets of parents: ", paste(head(dup, 5), collapse = ", "), call. = FALSE)
  parents
}
