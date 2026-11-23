# Files a server version changed

Files a server version changed

## Usage

``` r
mm_version_files(project, version)
```

## Arguments

- project:

  Character. `namespace/project`.

- version:

  Character. `"vN"`.

## Value

Data frame of `path` and `checksum` (`NA` where the server gave none)
for every file added, updated or removed.
