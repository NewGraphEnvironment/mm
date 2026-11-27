# Storage a Mergin Workspace Uses Against Its Quota

Reads the workspace's usage record from the server, so a caller can
check that a large push fits before making it.

## Usage

``` r
mm_workspace_usage(workspace = NULL)
```

## Arguments

- workspace:

  Character. Workspace name. `NULL` (default) resolves the one this
  account owns - see
  [`mm_workspaces()`](https://www.newgraphenvironment.com/mm/reference/mm_workspaces.md).

## Value

One-row tibble: `workspace`, `storage_usage` and `storage_quota`
(bytes).

## See also

Other mergin:
[`mm_conflicts()`](https://www.newgraphenvironment.com/mm/reference/mm_conflicts.md),
[`mm_download()`](https://www.newgraphenvironment.com/mm/reference/mm_download.md),
[`mm_file_get()`](https://www.newgraphenvironment.com/mm/reference/mm_file_get.md),
[`mm_files()`](https://www.newgraphenvironment.com/mm/reference/mm_files.md),
[`mm_list()`](https://www.newgraphenvironment.com/mm/reference/mm_list.md),
[`mm_local_version()`](https://www.newgraphenvironment.com/mm/reference/mm_local_version.md),
[`mm_workspaces()`](https://www.newgraphenvironment.com/mm/reference/mm_workspaces.md)

## Examples

``` r
if (FALSE) { # \dontrun{
u <- mm_workspace_usage()
u$storage_quota - u$storage_usage
} # }
```
