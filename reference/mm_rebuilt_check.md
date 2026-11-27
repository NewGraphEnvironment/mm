# Check a GeoPackage the server rebuilt from diffs

The server stores a GeoPackage version whose change carries a geodiff
`diff` as the base file plus diffs, and `/v1/project/raw` rebuilds it on
request. The rebuilt bytes differ from the file the pushing client
checksummed, so the checksum cannot verify it. Measured over the `acme`
workspace (2026-11-16): 274 of 575 form GeoPackage fetches failed the
checksum, every one at a version whose change was a diff, and each
passed `PRAGMA integrity_check` and held exactly its predecessor's rows
plus the diff's inserts minus its deletes.

## Usage

``` r
mm_rebuilt_check(project, file, version, path_out)
```

## Arguments

- project, file, version:

  Character. The fetch that failed its checksum.

- path_out:

  Character. The fetched file.

## Value

List: `ok`, `reason`, `changed` (the version that last changed the file)
and `previous` (the version before it).

## Details

So that is the test here. The record of `version` itself is read first:
when the file changed there, it says whether as a diff. Only when it did
not is the file's history asked for the last change at or before
`version`. The history cannot be read first, because the server's
history of a path covers it only from its latest add or removal
(measured 2026-11-27: a path removed at v110 had a history of that
removal alone, and one added again at v161 had nothing before v161, so
two of three sampled rebuilt fetches were refused). A change that was
not a diff was uploaded whole and must match by checksum, so it is
refused. The rows are counted against the version just before the
change.

The checks run on temporary copies: opening a WAL-mode file read-only
creates `-wal` and `-shm` beside it, and nothing may land beside
`path_out`.
