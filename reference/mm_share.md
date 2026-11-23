# Share a Mergin Project with a Collaborator

Grant another Mergin user access to a project. Wraps `mergin share-add`
from the mergin-client CLI (see
[`mm_bin()`](https://www.newgraphenvironment.com/mm/reference/mm_bin.md)).

## Usage

``` r
mm_share(name, user, permissions = c("reader", "writer", "owner"))
```

## Arguments

- name:

  Character. Full Mergin project name as `namespace/project`.

- user:

  Character. Mergin username to grant access to.

- permissions:

  Character. One of `"reader"`, `"writer"`, or `"owner"`.

## Value

Invisible character - the username that was granted access.

## Examples

``` r
if (FALSE) { # \dontrun{
mm_share("acme/creek_2026", "field_tech_1", "writer")
} # }
```
