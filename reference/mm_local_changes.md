# Pending local changes of a Mergin project, as the client counts them

Wraps the helper's `local-changes` subcommand, which runs
mergin-client's own `get_push_changes()` and editor filter.

## Usage

``` r
mm_local_changes(path)
```

## Arguments

- path:

  Character. Local project directory.

## Value

List: `user` (the server's username for this login), `role`, `raw` and
`filtered`, each a list of `added`, `updated`, `removed` (paths) and
`total`, and `checksums`, a named character of the files that will be
uploaded whole (GeoPackages go up as diffs and are not listed).
