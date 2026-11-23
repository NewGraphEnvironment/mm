# Verify a `mergin download` actually produced a complete copy

Reads only the disk. `.mergin/mergin.json` is the server's own listing
for the version downloaded, written by the CLI as its last step, so
checking against it needs no server call - and a check that cannot fail
on a network blip is one whose failure can safely discard the copy.

## Usage

``` r
mm_download_check(path, output, project, version)
```

## Arguments

- path:

  Directory the download wrote to.

- output:

  Character vector - captured stdout/stderr from
  [`system2()`](https://rdrr.io/r/base/system2.html).

- project:

  `namespace/project`.

- version:

  The version the download was pinned to, e.g. `"v5"`.

## Value

Invisible character - `version`. Raises otherwise.

## Details

Size is compared for every file except a `.gpkg`/`.sqlite`. Upstream
size-checks those itself when the downloaded version is still the
latest, and skips them otherwise because the server may rebuild an older
one on demand - so a mismatch here would not be evidence of a bad
transfer.

Pulled out of
[`mm_download()`](https://www.newgraphenvironment.com/mm/reference/mm_download.md)
so it can be tested without the CLI, like
[`mm_create_check()`](https://www.newgraphenvironment.com/mm/reference/mm_create_check.md).
