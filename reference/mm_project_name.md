# Project Name from a Local Mergin Directory

Reads `.mergin/mergin.json` and returns the full project name as
`namespace/project`. Handles the three metadata formats found in the
wild (verified across a working set of field projects, 2026-07): a
combined `name = "namespace/project"`; a bare `name` plus a separate
`namespace` key; and the current client's bare `name` plus a `workspace`
object whose `name` is the namespace.

## Usage

``` r
mm_project_name(path)
```

## Arguments

- path:

  Character. Path to the local Mergin project directory.

## Value

Character scalar, e.g. `"acme/river_survey"`.

## Examples

``` r
if (FALSE) { # \dontrun{
mm_project_name("~/projects/river_survey")
} # }
```
