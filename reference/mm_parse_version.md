# Parse the new project version from mergin push output

Looks for `"new project version vXX"` in the captured push output. If
not found there, falls back to scanning `client-log.txt`.

## Usage

``` r
mm_parse_version(push_output, log_path)
```

## Arguments

- push_output:

  Character vector from `system2("mergin", "push")`.

- log_path:

  Character. Path to client-log.txt for fallback parsing, or `NULL` to
  skip the fallback (when `push_output` already carries the relevant log
  lines).

## Value

Character version string (e.g., `"v123"`), or `NA_character_`.
