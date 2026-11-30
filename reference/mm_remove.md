# Remove a Mergin Maps Project

Permanently delete a project from the Mergin Maps server. Wraps
`mergin remove` from the mergin-client CLI (see
[`mm_bin()`](https://www.newgraphenvironment.com/mm/reference/mm_bin.md)).

## Usage

``` r
mm_remove(name, confirm = FALSE)
```

## Arguments

- name:

  Character. Full Mergin project name as `namespace/project`.

- confirm:

  Logical. Must be `TRUE` to actually delete the project. Default is
  `FALSE`, which errors with a reminder.

## Value

Invisible character - the name of the removed Mergin project.

## Details

This is destructive - the project and all its data are removed from the
server with no recovery. The local project directory is not touched.

The CLI exits 0 when a removal fails (a missing project answers
`HTTP Error: 404`), so the removal is checked: the CLI must print
`Remote project removed` and no failure line, and
[`mm_list()`](https://www.newgraphenvironment.com/mm/reference/mm_list.md)
for the project's namespace must no longer list it. A listing that
cannot be read is an error saying the removal is unverified.

To prevent accidental deletion, you must explicitly pass
`confirm = TRUE`.

## Examples

``` r
if (FALSE) { # \dontrun{
mm_remove("acme/test_project", confirm = TRUE)
} # }
```
