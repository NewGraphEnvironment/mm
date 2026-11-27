# Workspaces Visible to the Authenticated Mergin Account

Which Mergin workspaces this account can see, and the role it holds in
each.

## Usage

``` r
mm_workspaces()
```

## Value

Tibble with columns `id`, `name`, `role`.

## Details

A project's namespace is not derivable from anything in this repository,
and the server answers a wrong one with `HTTP 404` and no hint about
what was wrong. The obvious workaround - reading `workspace$name` out of
a cloned project's `.mergin/mergin.json` - needs the clone that
[`mm_file_get()`](https://www.newgraphenvironment.com/mm/reference/mm_file_get.md)
exists to avoid. This asks the server instead.

## See also

Other mergin:
[`mm_conflicts()`](https://www.newgraphenvironment.com/mm/reference/mm_conflicts.md),
[`mm_download()`](https://www.newgraphenvironment.com/mm/reference/mm_download.md),
[`mm_file_get()`](https://www.newgraphenvironment.com/mm/reference/mm_file_get.md),
[`mm_files()`](https://www.newgraphenvironment.com/mm/reference/mm_files.md),
[`mm_list()`](https://www.newgraphenvironment.com/mm/reference/mm_list.md),
[`mm_local_version()`](https://www.newgraphenvironment.com/mm/reference/mm_local_version.md),
[`mm_workspace_usage()`](https://www.newgraphenvironment.com/mm/reference/mm_workspace_usage.md)

## Examples

``` r
if (FALSE) { # \dontrun{
mm_workspaces()
#> id     name      role
#> 1234  acme  owner
} # }
```
