# Fetch One File From a Mergin Project Without Cloning It

Download a single file straight from the server. One measured project
was 327 MB and its `.qgs` 2.2 MB, so reading a project file out of a
clone costs about 150x what the task needs.

## Usage

``` r
mm_file_get(project, file, path_out, version = NULL, overwrite = FALSE)
```

## Arguments

- project:

  Character. `namespace/project`.

- file:

  Character. Path within the project, e.g. `"demo.qgs"`.

- path_out:

  Character. Local destination **file** (not a directory). Parent
  directories are created.

- version:

  Character. `"vN"`, or `NULL` (default) for HEAD.

- overwrite:

  Logical. Replace `path_out` if it exists. Default `FALSE` - a fetched
  `.qgs` landing on top of a live project file is the expensive mistake
  this guards.

## Value

Invisibly, `path_out`.

## What is verified

The file's checksum, against what the server reported for that version -
not just that something arrived. The download reads in chunks and treats
a short read as end-of-file, so a truncated transfer produces a
plausible-looking file rather than an error. Checking bytes on disk is
the pattern this subsystem already uses in place of trusting an exit
code; the checksum is that, one step stronger, and it is free because
the file listing already carries it.

One exception. A GeoPackage whose change at a version was a geodiff
`diff` is stored as diffs and rebuilt by the server on request, so its
bytes cannot match the checksum the pushing client computed. For a
`.gpkg` or `.sqlite` that fails its checksum, the last change at or
before `version` is looked up: if it was a diff, the file is accepted
when `PRAGMA integrity_check` is `ok` and every table the change touched
holds the previous version's rows plus its inserts minus its deletes,
and a message says so. That costs one more download, of the previous
version. A change uploaded whole, and any other file type, must match by
checksum.

## See also

Other mergin:
[`mm_conflicts()`](https://www.newgraphenvironment.com/mm/reference/mm_conflicts.md),
[`mm_download()`](https://www.newgraphenvironment.com/mm/reference/mm_download.md),
[`mm_files()`](https://www.newgraphenvironment.com/mm/reference/mm_files.md),
[`mm_list()`](https://www.newgraphenvironment.com/mm/reference/mm_list.md),
[`mm_local_version()`](https://www.newgraphenvironment.com/mm/reference/mm_local_version.md),
[`mm_workspace_usage()`](https://www.newgraphenvironment.com/mm/reference/mm_workspace_usage.md),
[`mm_workspaces()`](https://www.newgraphenvironment.com/mm/reference/mm_workspaces.md)

## Examples

``` r
if (FALSE) { # \dontrun{
mm_file_get("acme/demo", "demo.qgs",
                    fs::path(tempdir(), "demo.qgs"))
} # }
```
