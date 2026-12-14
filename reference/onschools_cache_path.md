# Where the downloaded data is kept

The folder that holds the downloaded releases. It is, in this order: the
environment variable `ONSCHOOLS_CACHE_PATH`, the option
`onschools.cache_path`, or the user's data folder for the package
([`tools::R_user_dir()`](https://rdrr.io/r/tools/userdir.html)).

## Usage

``` r
onschools_cache_path()
```

## Value

The path of the folder, as a string. The folder may not exist yet.

## Examples

``` r
onschools_cache_path()
#> [1] "/home/runner/.local/share/R/OnSchools"
```
