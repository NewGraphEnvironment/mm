# Resolve a when-spec to a Mergin version tag

Accepts `"vN"` directly, `NULL` (-\> current HEAD), or a date-ish value
which is converted to the last version strictly before the date.

## Usage

``` r
mm_resolve_version(project, when, arg = "when")
```

## Arguments

- project:

  Character. `namespace/project`.

- when:

  Date, POSIXct, ISO-8601 string, `"vN"`, or `NULL`.

- arg:

  Character. Argument name for error messages.

## Value

Character scalar `"vN"`.
