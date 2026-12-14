# Remove a release from the cache

Remove a release from the cache

## Usage

``` r
onschools_remove(version)
```

## Arguments

- version:

  The version to remove, as
  [`onschools_cache()`](https://OnSchools.data.Locklin.science/reference/onschools_cache.md)
  lists it.

## Value

The removed folder, invisibly.

## Examples

``` r
# A release in a temporary cache, removed
withr::with_envvar(c(ONSCHOOLS_CACHE_PATH = tempfile()), {
  dir.create(file.path(onschools_cache_path(), "2026-01-01"), recursive = TRUE)
  file.create(file.path(onschools_cache_path(), "2026-01-01", "manifest.json"))
  onschools_remove("2026-01-01")
  onschools_cache()
})
#> # A tibble: 0 × 4
#> # ℹ 4 variables: version <chr>, folder <chr>, size_mb <dbl>, in_use <lgl>
```
