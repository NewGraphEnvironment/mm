# The Version a Local Copy Was Last Synced To

The version the local directory was last synced to. `NA_character_` when
the metadata file is missing or unreadable.

## Usage

``` r
mm_local_version(path)
```

## Arguments

- path:

  Character. Path to the local Mergin project directory.

## Value

Character version string (e.g., `"v194"`), or `NA_character_`.

## See also

Other mergin:
[`mm_conflicts()`](https://www.newgraphenvironment.com/mm/reference/mm_conflicts.md),
[`mm_download()`](https://www.newgraphenvironment.com/mm/reference/mm_download.md),
[`mm_file_get()`](https://www.newgraphenvironment.com/mm/reference/mm_file_get.md),
[`mm_files()`](https://www.newgraphenvironment.com/mm/reference/mm_files.md),
[`mm_list()`](https://www.newgraphenvironment.com/mm/reference/mm_list.md),
[`mm_workspace_usage()`](https://www.newgraphenvironment.com/mm/reference/mm_workspace_usage.md),
[`mm_workspaces()`](https://www.newgraphenvironment.com/mm/reference/mm_workspaces.md)

## Examples

``` r
d <- fs::path(tempdir(), "demo")
fs::dir_create(fs::path(d, ".mergin"))
jsonlite::write_json(list(version = "v12"),
                     fs::path(d, ".mergin", "mergin.json"), auto_unbox = TRUE)
mm_local_version(d)
#> [1] "v12"
mm_local_version(tempdir())
#> [1] NA
```
