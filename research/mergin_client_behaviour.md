# What the mergin client does, measured, for mm's push, sync and fetch

**Verified:** 2026-11-29 (pull, status, remove and share, #4; push, sync and fetch 2026-11-19; file history 2026-11-27) against mergin-client 0.14.2 (read from source) and the `acme` workspace · **Produced by:** source reads of `cli.py`, `client.py`, `client_push.py`, `client_pull.py`, `merginproject.py`, `editor.py`; live probes against a working workspace, the last on scratch projects created and removed for the purpose.

This is the behaviour `mm_push()`, `mm_sync()`, `mm_push_verify()`, `mm_sync_diagnose()`, `mm_file_get()`, `mm_pull()`, `mm_status()`, `mm_remove()`, `mm_share()` and `mm_collaborators()` are built on. Re-verify it when the client is upgraded: every rule below is a fact about someone else's release.

## The CLI exits 0 on failure

`cli.py`'s `push`, `pull` and `sync` catch `ClientError`, `InvalidProject`, `KeyboardInterrupt` and any other `Exception`, print a line, and return. The lines are `Error: <ClientError text>`, `Invalid project directory (...)`, `Cancelling...` and `Unhandled exception!`. A failed login prints `Unable to log in: ...` or `Missing authorization data...` from `get_client()` and returns. A `ClientError` renders its HTTP status as `HTTP Error: 404`. The literal `ClientError` appears only inside a traceback. `_print_unhandled_exception()` prints `Unhandled exception!` and the traceback and returns, so that path exits 0 too (`cli.py` imports the `sys` and `traceback` it uses). A bad `MERGIN_AUTH` prints `Detail: Auth token error: ...` and exits 0, a line none of the others match. Apart from a command that catches nothing (below), a non-zero exit means a crash or a kill. Measured: `system2(stdout = TRUE)` reports 139 or 137, never 0.

## Pull, status, remove and share

- **`pull`** prints `Done` after a pull and `Project is up to date` when there is nothing to fetch (live, 2026-11-29: a real pull's output is an empty progress-bar line, then `Done`). Its log lines are `--- pull finished -- at version vN` on success and `--- pull aborted` (or `--- pull cancelled`) on failure. The unfinished pull state (below) also prints `Done`. On a server that advertises `v2_pull_enabled`, the pull asks for its delta by the project id in `mergin.json`, not the name, and writes the server's metadata (the current name included) at the end, so a project renamed on the server still pulls; `mm_pull()` asks the server's version by id for that reason (`project_info()` takes an id).
- **`status`** prints `### Server changes:`, `### Local changes:` and `### Local changes summary ###` whenever it computed a report; every failure prints in their place.
- **`remove`** prints `Remote project removed` on success. A missing project, including one removed a moment before, is `Error: ... HTTP Error: 404`, exit 0 (live). A name with more than one slash prints `Incorrect namespace/project format` and exits 0. `delete_project()` only schedules the deletion, but the project drops out of `projects-list` at once (live), so the listing is a verdict.
- **`share` and `share-add`** catch nothing: a `ClientError` (a missing project; `editor` on a server before 2024.4.0, refused as `Unsupported permission level`) is a traceback and exit 1. Only a failed login exits 0 there.
- **`share`** prints each user at the highest role on a server with editors; without them it prints every owner and writer again as `reader`, since its dedup tests `not in editors`. The lists it reads (`project_user_permissions()`, the v1 project access) hold grants made on the project only: on a new workspace project all four are empty, and the workspace owner who created it is not listed (live). A `share-add` grant does appear in them (live).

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
