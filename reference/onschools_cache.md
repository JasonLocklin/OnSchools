# The releases in the cache

Lists the releases downloaded into
[`onschools_cache_path()`](https://OnSchools.data.Locklin.science/reference/onschools_cache_path.md).
[`onschools_connect()`](https://OnSchools.data.Locklin.science/reference/onschools_connect.md)
uses the latest.

## Usage

``` r
onschools_cache()
```

## Value

A tibble with one row per release: its version, folder, size in
megabytes and whether it is the one in use.

## Examples

``` r
onschools_cache()
#> # A tibble: 0 × 4
#> # ℹ 4 variables: version <chr>, folder <chr>, size_mb <dbl>, in_use <lgl>
```
