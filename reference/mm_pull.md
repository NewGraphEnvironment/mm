# Pull Server Changes for a Mergin Project

Fetch updates from the Mergin Maps server for a local project. Wraps
`mergin pull` from the mergin-client CLI. Always run before
[`mm_push()`](https://www.newgraphenvironment.com/mm/reference/mm_push.md)
to avoid conflicts.

## Usage

``` r
mm_pull(path)
```

## Arguments

- path:

  Character. Path to the local Mergin project directory.

## Value

Invisible character vector - the captured pull output.

## Examples

``` r
if (FALSE) { # \dontrun{
mm_pull("~/projects/river_survey")
} # }
```
