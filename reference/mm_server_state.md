# Server versions of a project from a given version on

Server versions of a project from a given version on

## Usage

``` r
mm_server_state(project, since = 1L)
```

## Arguments

- project:

  Character. `namespace/project`.

- since:

  Integer. First version number to list.

## Value

List: `versions` (data frame of `version`, `num`, `author`), `version`
(the latest, `"vN"`) and `num`.
