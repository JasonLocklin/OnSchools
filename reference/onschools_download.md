# Download the data

Downloads a release of the data (about 45 MB of parquet files) into the
cache folder,
[`onschools_cache_path()`](https://OnSchools.data.Locklin.science/reference/onschools_cache_path.md),
in a folder named by the release's version. The function checks every
file against the release's manifest, and it does not keep a release with
a missing or different file. In an interactive session the function asks
before it writes anything.

## Usage

``` r
onschools_download(version = "latest", ask = interactive())
```

## Arguments

- version:

  The release to download: `"latest"`, or a version as a date
  (`"2026-12-13"`). A script that names its version gets the same data
  every time it runs.

- ask:

  Ask before downloading. `TRUE` in an interactive session.

## Value

The folder of the downloaded release, invisibly, or `NULL` with a
message when the release cannot be reached.

## Details

The files come from the release's tag on GitHub. Set the option
`onschools.base_url` to download from a mirror laid out the same way:
`<base_url>/download/<version>/<file>` for a version, and
`<base_url>/latest/download/<file>` for the latest.

## Examples

``` r
if (FALSE) { # interactive()
onschools_download()
}
```
