# What the mergin client does, measured, for mm's push, sync and fetch

**Verified:** 2026-11-19 (file history 2026-11-27) against mergin-client 0.14.2 (read from source) and the `acme` workspace · **Produced by:** source reads of `cli.py`, `client.py`, `client_push.py`, `client_pull.py`, `merginproject.py`, `editor.py`; live probes against a working workspace.

This is the behaviour `mm_push()`, `mm_sync()`, `mm_push_verify()`, `mm_sync_diagnose()` and `mm_file_get()` are built on. Re-verify it when the client is upgraded: every rule below is a fact about someone else's release.

## The CLI exits 0 on failure

`cli.py`'s `push`, `pull` and `sync` catch `ClientError`, `InvalidProject`, `KeyboardInterrupt` and any other `Exception`, print a line, and return. The lines are `Error: <ClientError text>`, `Invalid project directory (...)`, `Cancelling...` and `Unhandled exception!`. A failed login prints `Unable to log in: ...` or `Missing authorization data...` from `get_client()` and returns. A `ClientError` renders its HTTP status as `HTTP Error: 404`. The literal `ClientError` appears only inside a traceback. `_print_unhandled_exception()` references names that do not exist, so that path raises NameError and exits 1. Apart from that, a non-zero exit means a crash or a kill. Measured: `system2(stdout = TRUE)` reports 139 or 137, never 0.

## One version holds at most 100 changes

`MAX_UPLOAD_CHANGES = 100` (`common.py`). `LocalProjectChanges.__post_init__` trims added and then updated to 100 together. **Removals are not capped.** `mergin push` uploads one batch. `mergin sync` loops: it pulls, pushes a batch, recounts the editor-filtered changes, and repeats while any remain. A retryable `ClientError` restarts the loop, and those errors fire only where the server created no version.

## Pending changes, and their side effects

`MerginProject.get_push_changes()` checkpoints and VACUUMs a GeoPackage that has a `-wal`. It writes one `<file>-diff-<uuid>` changeset into `.mergin/` for each changed GeoPackage, and logs to `client-log.txt`. `mergin status` does the same. `filter_changes()` (editor role only) drops updated QGIS project files and **rewrites `changes["updated"]` in place**. A file uploaded whole keeps its checksum on the server; a GeoPackage pushed as a diff does not.

## Write order

| operation | order |
|---|---|
| push (`push_project_finalize`) | server POST creates the version, then `update_metadata()` writes `mergin.json`, then `apply_push_changes()` patches the `.mergin/` base files, then the diff files are removed, then `--- push finished - new project version vN` is logged |
| pull (`pull_project_finalize`) | base files patched and pull actions applied, then `update_metadata()`, then `--- pull finished -- at version vN` |

So a local version with no `finished` line for it is a version the client did not finish applying. A local version bumped while the CLI printed a failure means the base files may be stale.

## The unfinished pull state

When a rebase cannot write its conflicted copy (a GeoPackage held open), the pull still writes `mergin.json` with the pulled version. It leaves `.mergin/unfinished_pull/` and logs `--- failed to complete pull -- project left in the unfinished pull state`. The next push refuses up front. The client's own repair is the next pull, which keeps local edits as a conflicted copy, so the advice is to sync again, never to take a fresh copy.

## A GeoPackage version pushed as a diff is rebuilt on fetch

`/v1/project/raw` with `diff: false` rebuilds such a version from the base file and the diffs, so its bytes never match the checksum the pushing client computed. Measured over the workspace on 2026-11-16: 274 of 575 form GeoPackage fetches failed the checksum, every one a diff version, with correct content. `project_file_history_info(project, path)` returns `history` keyed by version, each with `change` and a `diff` object. The version record's `changesets[[path]]$summary` is a list of `{table, insert, update, delete}`. At a version where the file did not change, the record says nothing about it, so the last change must come from the history. The history covers a path only from its latest add or removal (2026-11-27, live): a path removed at v110 had a history of that removal alone, and one added again at v161 had nothing before it, so 2 of 3 sampled rebuilt fetches found no change at the version asked. So the version's own record is read first, and the history only when that version did not change the file; after that, 12 of 12 sampled rebuilt fetches passed. A version the history does not reach and which did not change the file is still refused. Live, 2026-11-19: one project's `tracking_layer.gpkg` v33 (last changed v31, a diff) and another's `form_samples.gpkg` v140 (last changed v122) pass on `integrity_check` plus row counts.

## Who pushed a version

The server's `author` is the login's username (`mc.username()`, for example `acme_user`), not the `MERGIN_USERNAME` value, which may be an email. One person on one login pushes from desktop and phone alike, so author alone cannot say "this process". Matching changed paths against the pending set, plus whole-file checksums, can.
