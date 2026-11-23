# Parse mergin share output into a tibble

Parse mergin share output into a tibble

## Usage

``` r
mm_parse_share(out, project)
```

## Arguments

- out:

  Character vector from `mergin share PROJECT`.

- project:

  Character scalar project name (for the project column).

## Value

Tibble with columns `project`, `user`, `permissions`.
