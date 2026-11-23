# Say whether a failed sync left the copy unsafe to sync again

The obvious next step after a failed sync is to run it again, and a sync
starts with a pull. When a batch reached the server but the local
metadata stayed behind, or the client failed to apply a pushed version
to its base files, that pull can rebase our own changes onto themselves
and duplicate rows. So the server is asked before the message is
written. Never raises: a diagnosis that cannot be made says so.

## Usage

``` r
mm_sync_diagnose(path, pre_version, pending_pre, lines)
```

## Arguments

- path:

  Character. Local project directory.

- pre_version:

  Character. Local version before the sync.

- pending_pre:

  List from
  [`mm_local_changes()`](https://www.newgraphenvironment.com/mm/reference/mm_local_changes.md),
  before the sync.

- lines:

  Character. CLI output and this call's client-log lines.

## Value

Character, `""` when there is nothing to add.
