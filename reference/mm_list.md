# List Mergin Projects Without Cloning Them

Every project in a workspace, with the version, size and conflict state
the server reports. Nothing is downloaded.

## Usage

``` r
mm_list(workspace = NULL)
```

## Arguments

- workspace:

  Character. Mergin workspace (namespace). `NULL` (default) resolves the
  one this account owns - see
  [`mm_workspaces()`](https://www.newgraphenvironment.com/mm/reference/mm_workspaces.md).

## Value

Tibble with columns `project` (`namespace/name`), `version`, `size`
(bytes), `updated` (POSIXct, UTC), `permissions` (the granted ones, e.g.
`"delete,update,upload"`) and `has_conflict`.

## Details

`size` is bytes rather than a formatted string, because the point of
this function is deciding what is worth fetching.

## See also

Other mergin:
[`mm_conflicts()`](https://www.newgraphenvironment.com/mm/reference/mm_conflicts.md),
[`mm_download()`](https://www.newgraphenvironment.com/mm/reference/mm_download.md),
[`mm_file_get()`](https://www.newgraphenvironment.com/mm/reference/mm_file_get.md),
[`mm_files()`](https://www.newgraphenvironment.com/mm/reference/mm_files.md),
[`mm_local_version()`](https://www.newgraphenvironment.com/mm/reference/mm_local_version.md),
[`mm_workspace_usage()`](https://www.newgraphenvironment.com/mm/reference/mm_workspace_usage.md),
[`mm_workspaces()`](https://www.newgraphenvironment.com/mm/reference/mm_workspaces.md)

## Examples

``` r
if (FALSE) { # \dontrun{
mm_list()
mm_list("acme")
} # }
```
