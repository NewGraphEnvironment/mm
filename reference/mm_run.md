# Run a Mergin binary and keep what it says

The one place a Mergin subprocess is started: the helper's Python and
the `mergin` CLI both come through here. Two jobs, each of which used to
be repeated at every call site and got missed at some of them.

## Usage

``` r
mm_run(bin, args, what, dir = NULL, merge = FALSE, error = TRUE)
```

## Arguments

- bin:

  Character. The binary.

- args:

  Character. Raw arguments, unquoted.

- what:

  Character. What is being run, for the error message.

- dir:

  Character or `NULL`. Working directory for the call.

- merge:

  Logical. Interleave stderr with stdout.

- error:

  Logical. Raise on a non-zero exit.

## Value

Character vector of stdout lines, with attributes `status` (integer, 0
on success) and `stderr` (character).

## Details

- **Quoting.** [`system2()`](https://rdrr.io/r/base/system2.html) runs
  through `/bin/sh -c`, so an argument holding a space or a shell
  metacharacter splits or misparses. Every argument is
  [`shQuote()`](https://rdrr.io/r/base/shQuote.html)d here, and callers
  pass raw values - a caller that quotes as well would be quoted twice.

- **stderr.** It is captured to a file and folded into the error on a
  non-zero exit, so the helper's own `SystemExit("...")` text reaches
  the R error rather than scrolling past on the console. With
  `merge = TRUE` it is interleaved with stdout instead, which is what
  the CLI's progress and error lines need.
