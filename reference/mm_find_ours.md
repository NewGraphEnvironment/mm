# Find a server version this login pushed from these pending changes

A version is taken for ours when its author is this login, every path it
changed was pending here (a subset: one version holds at most 100
changes), and every file it uploaded whole carries the checksum the file
has here. The last test is what separates our version from one another
device pushed under the same login. A version no checksum confirmed - it
changed only GeoPackages (uploaded as diffs), only removed files, or
files the server listed without a checksum - cannot be told apart that
way, and says so (`unconfirmed`).

## Usage

``` r
mm_find_ours(project, versions, after, pending)
```

## Arguments

- project:

  Character. `namespace/project`.

- versions:

  Data frame from
  [`mm_server_state()`](https://www.newgraphenvironment.com/mm/reference/mm_server_state.md).

- after:

  Integer. Only versions numbered above this are considered.

- pending:

  List from
  [`mm_local_changes()`](https://www.newgraphenvironment.com/mm/reference/mm_local_changes.md).

## Value

`NULL`, or a list of `version` (the latest match) and `unconfirmed`.
