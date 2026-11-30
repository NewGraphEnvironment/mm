# Pull Server Changes for a Mergin Project

Fetch updates from the Mergin Maps server for a local project. Wraps
`mergin pull` from the mergin-client CLI. Always run before
[`mm_push()`](https://www.newgraphenvironment.com/mm/reference/mm_push.md)
to avoid conflicts.

## Usage

``` r
mm_pull(path)
```

## Arguments

- path:

  Character. Path to the local Mergin project directory.

## Value

Invisible character vector - the captured pull output.

## Details

The CLI exits 0 when a pull fails, so the outcome is checked rather than
read from the exit code. The server's version is read before the call,
by the project's id as the client's own pull asks (a server that cannot
be asked, or is behind the local copy, stops the pull before it starts),
and after it:

- the CLI printed `Done` or `Project is up to date`, and no failure
  line;

- the client logged no failure for this call, and logged the pull
  finished at the new local version when the version moved;

- the local version is at least that server version;

- the client did not leave the project in its unfinished pull state (a
  GeoPackage held open while a pull had to write a conflicted copy).
  That pull still prints `Done` and moves the local version.

Any failure, including a non-zero exit, is an error carrying the CLI
output and the client log lines this call wrote.

## Examples

``` r
if (FALSE) { # \dontrun{
mm_pull("~/projects/river_survey")
} # }
```
