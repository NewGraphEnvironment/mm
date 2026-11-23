# Discard a failed first download, then raise

`reserve` is the private directory
[`mm_download()`](https://www.newgraphenvironment.com/mm/reference/mm_download.md)
created ([`dir.create()`](https://rdrr.io/r/base/files2.html) returned
TRUE, mode 0700) and gave the CLI to download into, so everything in it
is the failed download's. It is never deleted through a symlink. The
tail of the CLI's own log is kept in the error, because the CLI prints
only a one-line `Error:` and the detail is in the file being removed.

## Usage

``` r
mm_download_discard(reserve, staging, msg)
```

## Arguments

- reserve:

  The private directory this call created.

- staging:

  The download directory inside it.

- msg:

  Character - the failure being reported.

## Value

Never returns; raises.
