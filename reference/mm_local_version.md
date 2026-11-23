# Local synced version from .mergin/mergin.json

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
