# Verify a `mergin create` actually took effect

The mergin CLI returns exit 0 in some failure modes (e.g. namespace
exists but isn't a writable workspace) without creating the project on
the server or the local `.mergin/` scaffold. This helper raises if
either signal of a real success is missing. Pulled out as its own
function so it can be tested without mocking
[`system2()`](https://rdrr.io/r/base/system2.html).

## Usage

``` r
mm_create_check(path, output, name)
```

## Arguments

- path:

  Project directory passed to `mergin create --from-dir`.

- output:

  Character vector - captured stdout/stderr from
  [`system2()`](https://rdrr.io/r/base/system2.html).

- name:

  `namespace/project` passed to `mergin create`.

## Value

Invisible TRUE on pass; raises on fail.
