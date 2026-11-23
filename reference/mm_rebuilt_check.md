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
and `previous` (the change before it).

## Details

So that is the test here. `version` may be one where the file did not
change; its record then says nothing about the file, so the last change
at or before it is found in the file's history. A change that was not a
diff was uploaded whole and must match by checksum, so it is refused.

The checks run on temporary copies: opening a WAL-mode file read-only
creates `-wal` and `-shm` beside it, and nothing may land beside
`path_out`.
