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
UTC).

## Examples

``` r
if (FALSE) { # \dontrun{
mm_changeset("acme/river_survey", "v86")
} # }
```
