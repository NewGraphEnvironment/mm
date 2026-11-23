# Verify a push actually created a server version

Called when the push output carried no fresh `new project version` line.
The mergin CLI exits 0 in several failure modes - notably when every
chunk uploads but the server's finalize `POST` times out (504) and no
version is created - and in one success mode the log line goes missing
while the server has advanced. So the server is asked, and nothing here
returns `NA`: every outcome is a version or an error.

## Usage

``` r
mm_push_verify(path, pre_version, output_lines, pending, failed = FALSE)
```

## Arguments

- path:

  Character. Path to the local Mergin project directory.

- pre_version:

  Character. Local version captured before the push.

- output_lines:

  Character. Push stdout plus the client-log lines written by this push.

- pending:

  List from
  [`mm_local_changes()`](https://www.newgraphenvironment.com/mm/reference/mm_local_changes.md),
  read before the push.

- failed:

  Logical. The CLI exited non-zero; counts as a failure line.

## Value

Character version string.

## Details

Outcomes:

- local metadata bumped past the pre-push version, no failure line - our
  push landed; returns it. With a failure line (or a non-zero exit) it
  is an error: the client writes `mergin.json` before applying the push
  to its base files, so those may be stale.

- server above the pre-push version and one of the new versions is ours
  ([`mm_find_ours()`](https://www.newgraphenvironment.com/mm/reference/mm_find_ours.md):
  its author is this login, every path it changed was pending here, and
  every file it uploaded whole has the checksum it has here) while local
  metadata stayed behind: an error saying it landed as `vN`. A pull now
  could rebase our own GeoPackage diff onto itself and duplicate rows,
  so the remedy is a fresh copy. A match no checksum could confirm says
  so.

- server above, none ours, changes were pending - another machine pushed
  and ours did not land: an error.

- server above, nothing pending, no failure line - nothing to push; the
  local version is returned and the pull it needs is named.

- server equal, with pending changes or a failure line - no version was
  created: an error. Without either, a no-op: returns the version.

- the project is gone (HTTP 404), the server cannot be asked, the
  pre-push version is unknown, or the server is behind the local
  metadata: an error.
