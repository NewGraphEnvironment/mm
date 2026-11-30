# List Collaborators on Mergin Projects

Build a tibble of user permissions across one or more Mergin projects,
read from the server through the bundled helper
(`MerginClient.project_user_permissions()`). When `project` is `NULL`,
every project
[`mm_list()`](https://www.newgraphenvironment.com/mm/reference/mm_list.md)
finds in `namespace` is read.

## Usage

``` r
mm_collaborators(project = NULL, namespace = NULL)
```

## Arguments

- project:

  Character vector of full project names as `namespace/project`. If
  `NULL`, all projects under `namespace` are listed. Exactly one of
  `project` or `namespace` must be supplied.

- namespace:

  Character scalar. Workspace to enumerate when `project` is `NULL`.

## Value

Tibble with columns `project`, `user`, `permissions`.

## Details

These are the grants made on the project itself. A user who holds a role
through the workspace, the project's creator among them, is not listed.

Each user appears once per project, with the highest role held: `owner`,
`writer`, `editor` (servers at 2024.4.0 or later) or `reader`. A project
whose access cannot be read is an error, never an empty result:
`mergin share` prints a failed login and exits 0, which used to read as
"no collaborators".

## Examples

``` r
if (FALSE) { # \dontrun{
mm_collaborators("acme/river_survey")
mm_collaborators(namespace = "acme")
} # }
```
