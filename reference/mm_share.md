# Share a Mergin Project with a Collaborator

Grant another Mergin user access to a project. Wraps `mergin share-add`
from the mergin-client CLI (see
[`mm_bin()`](https://www.newgraphenvironment.com/mm/reference/mm_bin.md)).

## Usage

``` r
mm_share(name, user, permissions = c("reader", "editor", "writer", "owner"))
```

## Arguments

- name:

  Character. Full Mergin project name as `namespace/project`.

- user:

  Character. Mergin username to grant access to (not an email: the
  project's access lists hold usernames).

- permissions:

  Character. One of `"reader"`, `"editor"`, `"writer"` or `"owner"`.
  `"editor"` needs a server at 2024.4.0 or later; an older one refuses
  it.

## Value

Invisible character - the username that was granted access.

## Details

`share-add` prints a failed login and exits 0, so the grant is read back
with
[`mm_collaborators()`](https://www.newgraphenvironment.com/mm/reference/mm_collaborators.md):
`user` must be listed with the role asked or a higher one (reader \<
editor \< writer \< owner), compared without regard to case. A higher
role already held stands, since `share-add` only adds, and raises a
[`warning()`](https://rdrr.io/r/base/warning.html). Anything else is an
error carrying the CLI output, including a grant that cannot be read
back.

## Examples

``` r
if (FALSE) { # \dontrun{
mm_share("acme/creek_2026", "field_tech_1", "writer")
} # }
```
