# Show the Sync Status of a Mergin Project

Display pending local and server changes for a Mergin project directory.
Wraps `mergin status` from the mergin-client CLI. Run before
[`mm_sync()`](https://www.newgraphenvironment.com/mm/reference/mm_sync.md)
to preview what will be uploaded.

## Usage

``` r
mm_status(path)
```

## Arguments

- path:

  Character. Path to the local Mergin project directory.

## Value

Invisible character vector - the captured status output, line by line.

## Details

The CLI exits 0 when it cannot compute a status (a failed login, an
invalid project directory, a server error), printing the failure in
place of the report. So the report must carry its `### Server changes:`
and `### Local changes:` headings, with no failure line above them;
anything else is an error carrying the CLI output.

Note: a segfault on `mergin status` is a known issue after schema
changes (e.g., adding columns to a gpkg). If status segfaults, just call
[`mm_pull()`](https://www.newgraphenvironment.com/mm/reference/mm_pull.md)
then
[`mm_push()`](https://www.newgraphenvironment.com/mm/reference/mm_push.md)
directly.

## Examples

``` r
if (FALSE) { # \dontrun{
mm_status("~/projects/river_survey")
} # }
```
