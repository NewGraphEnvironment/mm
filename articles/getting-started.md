# Getting started with mm

Every chunk here talks to a Mergin Maps server with your credentials, so
none is run when the vignette is built: the output shown is abridged
from real runs.

## Overview

mm wraps the
[mergin-client](https://github.com/MerginMaps/mergin-py-client)
command-line client and Python library for creating, sharing, syncing
and inspecting QGIS projects on Mergin Maps. Field crews collect data on
phones with the Mergin Maps app; mm handles the office side from R.

## Setup

mm calls two things from Lutra Consulting’s `mergin-client`: the
`mergin` command and a Python interpreter that can import `mergin`.
Install them once:

    uv tool install mergin-client

mm finds them in this order: the `mm.python_venv` option, a source
checkout’s `inst/python/.venv`, a `uv tool` root, then `PATH` for the
command only. Check the whole stack, with where each piece was found,
before going to the field:

``` r

library(mm)
mm_healthcheck()
```

## Authentication

The mergin CLI reads credentials from environment variables. Set in
`~/.Renviron`:

    MERGIN_USERNAME=your_username
    MERGIN_PASSWORD=your_password

Or use a bearer token (from `mergin login`):

    MERGIN_AUTH=Bearer your_token_here

mm checks for these before any Mergin operation and errors with
actionable instructions if neither is set.

## Create a project

Push a local QGIS project directory to Mergin as a new project:

``` r

mm_create(
  "acme/field_2026",
  "~/projects/field_2026"
)
#> ℹ Creating Mergin project: acme/field_2026
#> ✔ Mergin project created: acme/field_2026
```

## Share with collaborators

Grant access to field crew members:

``` r

mm_share("acme/field_2026", "field_tech_1", "writer")
mm_share("acme/field_2026", "field_tech_2", "writer")
mm_share("acme/field_2026", "supervisor_1", "reader")
```

Permissions: `"reader"`, `"editor"` (servers at 2024.4.0 or later),
`"writer"` or `"owner"`. The client exits 0 when a grant fails, so
[`mm_share()`](https://www.newgraphenvironment.com/mm/reference/mm_share.md)
reads the project’s collaborators back and errors unless the user holds
the role asked or a higher one.
[`mm_collaborators()`](https://www.newgraphenvironment.com/mm/reference/mm_collaborators.md)
lists the grants made on the project itself, not roles a user holds
through the workspace.

## Check sync status

See what’s changed locally and on the server:

``` r

mm_status("~/projects/field_2026")
#> ### Server changes:
#> ### Local changes:
#> >>> Added:
#> + new_layer.gpkg
#> >>> Modified:
#> M form_site.gpkg
```

A status the client could not compute (a failed login, say) still exits
0, so a report without its headings is an error.

## Sync

Pull server changes (field data) and push local changes (updated layers)
until nothing local is left:

``` r

version <- mm_sync("~/projects/field_2026")
#> ℹ Syncing Mergin project
#> ✔ Synced (version v43; 2 batches pushed)
cat("Synced to", version)
```

The Mergin client uploads at most 100 added and updated files per
version, so a large change set lands as several versions, with a pull
before each.
[`mm_sync()`](https://www.newgraphenvironment.com/mm/reference/mm_sync.md)
checks the outcome rather than trusting the client’s exit code, which is
0 even when a sync fails: no local changes may remain, the server must
be at or above the local version, and the last version pushed must be
the local one and be recorded under your login. Anything else is an
error carrying the client’s output and log. Versions pulled between
batches are reported, and a conflicted copy a pull created raises a
warning.

## Pull and push separately

For more control, call pull and push individually:

``` r

mm_pull("~/projects/field_2026")
# ... review changes ...
version <- mm_push("~/projects/field_2026")
```

[`mm_pull()`](https://www.newgraphenvironment.com/mm/reference/mm_pull.md)
errors unless the local copy ends at or above the version the server had
when it started, with the client’s own success line and no failure
logged; a pull left in the client’s unfinished state (a GeoPackage held
open) says to close QGIS and pull again.

[`mm_push()`](https://www.newgraphenvironment.com/mm/reference/mm_push.md)
uploads one version. With more than 100 changes pending it pushes the
first batch, returns that version, and warns how many remain;
[`mm_sync()`](https://www.newgraphenvironment.com/mm/reference/mm_sync.md)
uploads the rest. A push the server did not record is an error, never a
missing version.

## Remove a project

Permanently delete a project from the Mergin server. Requires explicit
confirmation to prevent accidental deletion:

``` r

mm_remove("acme/test_project", confirm = TRUE)
#> ℹ Removing Mergin project: acme/test_project
#> ✔ Mergin project removed: acme/test_project
```

The removal counts only once the project is gone from the workspace’s
project list: the client answers a missing project with a 404 and exit
0.

The local project directory is not touched.

## Gotcha: close QGIS before syncing

When QGIS has a GeoPackage layer open, SQLite WAL mode creates sidecar
files (`*.gpkg-wal`, `*.gpkg-shm`). These can cause conflicts during
`mergin pull` or `push` because the diff engine can’t reconcile
in-flight transactions.

**Save and close the QGIS project before running
[`mm_sync()`](https://www.newgraphenvironment.com/mm/reference/mm_sync.md).**
