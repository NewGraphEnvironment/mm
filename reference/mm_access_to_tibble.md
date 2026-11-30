# One row per user, with the highest role a project's access lists give

A role's list also holds everyone above it (an owner is in `writers` and
`readers` too), so each user is kept at the first role, highest first,
whose list holds them. `editors` is absent on a server without that
role.

## Usage

``` r
mm_access_to_tibble(access, project)
```

## Arguments

- access:

  List from the helper's `collaborators`: `owners`, `writers`, `readers`
  and optionally `editors`, each usernames.

- project:

  Character scalar project name (for the project column).

## Value

Tibble with columns `project`, `user`, `permissions`.
