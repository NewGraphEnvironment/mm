# Per-File Changes at a Mergin Project Version

Returns a tibble of files added, removed, or updated at a specific
project version. Wraps `MerginClient.project_version_info()` via a
bundled helper script.

## Usage

``` r
mm_changeset(project, version)
```

## Arguments

- project:

  Character. Full project name as `namespace/project`.

- version:

  Character. Version tag, e.g. `"v86"`.

## Value

Tibble with columns `project`, `version`, `change` (one of `"added"`,
`"removed"`, `"updated"`), `path`, `size`, `checksum`, `mtime` (POSIXct,
UTC), `diff` (`TRUE` for an update pushed as a geodiff rather than as
the whole file) and `geodiff` (a list column: for a diff whose changeset
carries a summary, a tibble of `table`, `insert`, `update` and `delete`
row counts; `NULL` otherwise). The version itself is described by three
attributes: `user_agent` (the client that pushed it, which tells, for
example, the mobile app from the QGIS plugin or a script), `author` and
`created` (POSIXct, UTC); each is `NA` when the server gave none.

## Examples

``` r
if (FALSE) { # \dontrun{
cs <- mm_changeset("acme/river_survey", "v86")
attr(cs, "user_agent")
} # }
```
