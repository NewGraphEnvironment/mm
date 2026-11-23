# Flatten a mergin changes dict into a long tibble

Flatten a mergin changes dict into a long tibble

## Usage

``` r
mm_changes_to_tibble(changes, project, version)
```

## Arguments

- changes:

  List with `added`, `removed`, `updated` keys, each a list of file
  dicts.

- project:

  Character scalar.

- version:

  Character scalar.

## Value

Tibble with columns project, version, change, path, size, checksum,
mtime.
