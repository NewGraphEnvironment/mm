# Flatten a mergin changes dict into a long tibble

Flatten a mergin changes dict into a long tibble

## Usage

``` r
mm_changes_to_tibble(changes, project, version, changesets = NULL)
```

## Arguments

- changes:

  List with `added`, `removed`, `updated` keys, each a list of file
  dicts.

- project:

  Character scalar.

- version:

  Character scalar.

- changesets:

  List keyed by path, each holding the geodiff `summary` of a file
  updated as a diff, as the version record carries it. `NULL` when there
  are none.

## Value

Tibble with columns project, version, change, path, size, checksum,
mtime, diff, geodiff.
