# Task: Judge every mergin CLI call by its effect, not the exit code (#4)

mm calls the `mergin` CLI from nine places. Four judge the result by its effect on disk or on the server: `mm_create()`, `mm_download()`, `mm_push()` and `mm_sync()`. The other five (`mm_pull()`, `mm_remove()`, `mm_share()`, `mm_status()`, `mm_collaborators()`) treat a zero exit as success, and the CLI exits 0 on most failures it handles (`Error: `, `Invalid project directory`, `Cancelling...`, `Unable to log in`).

## Context

Five of mm's nine `mergin` CLI calls still treat exit 0 as success: `mm_pull()`, `mm_remove()`,
`mm_share()`, `mm_status()`, `mm_collaborators()`. The CLI exits 0 on most failures it handles, so
each can report success, or an empty answer, for an operation that did not happen. The other four
(create, download, push, sync) are already judged by their effect; this brings the last five in line.

## What the client source says (mergin-client 0.14.2, `cli.py` / `client.py` / `client_pull.py`)

- `pull`, `status`, `remove` catch `ClientError` and print `Error: ...` / `Invalid project
  directory` / `Unhandled exception!`, exit 0. A failed login anywhere prints `Unable to log in`
  or `Missing authorization data` and exits 0.
- `share` and `share-add` catch **nothing**: a `ClientError` (404, or `editor` refused on an
  older server as `Unsupported permission level`) is a traceback and exit 1. Only a failed login
  exits 0 there. *This corrects the issue's "the CLI may report a refused editor with exit 0":
  it exits 1; the role check is still what catches a login failure.*
- `pull` in the unfinished-pull state prints `Done`, exits 0, writes the new version into
  `mergin.json`, and logs `--- failed to complete pull -- project left in the unfinished pull state`.
  A version check alone passes it.
- `share` (the CLI read) on a server without editor support prints every owner and writer a
  second time as `reader` (its dedup tests `not in editors`, and `editors` is empty), so
  `mm_collaborators()` returns duplicate rows there today.
- A successful `status` always prints `### Server changes:` and `### Local changes:`.

## Decided at the gate

Decided in the plan as mechanism; plan approved by the owner 2026-11-29.

- **`mm_collaborators()` reads through the helper**, a new `collaborators` subcommand emitting
  `project_user_permissions()` as JSON; R keeps each user's highest role. The helper exits 1 on any
  error and `mm_py_json()` already refuses non-JSON, so the exit-0 login path is gone, and the
  old-server duplicate rows go with it. `mm_parse_share()` becomes unused and is removed with its
  tests. Why: one read with a real error contract instead of parsing text that can be an error.
- **`mm_status()` keeps the CLI** (its return is the CLI's text, a documented contract): the verdict
  is exit 0, both `###` headings present, and no `.mm_failure_re` line before the first heading.
- **`mm_pull()`**: before the call, the server version via `mm_server_state()` (an unreachable server
  errors before anything is pulled); after it, local version ≥ that, no `.mm_failure_re` line in the
  CLI output or this call's log slice (`mm_log_length()`/`mm_log_slice()`), and no unfinished-pull
  state (dir or log line), which gets the "close QGIS and pull again; do not take a fresh copy"
  message `mm_sync_diagnose()` already words. A non-zero exit is still an error.
- **`mm_share()`**: after `share-add`, the user must be in `mm_collaborators(name)` with **at least**
  the role asked (reader < editor < writer < owner). Higher already held: success plus a `warning()`
  that the existing role stands (share-add only adds). Absent or lower: error naming the CLI output
  and, since the list holds usernames, that an email is not a username. `editor` joins `match.arg()`;
  default stays `reader`.
- **`mm_remove()`**: afterwards `mm_list(<namespace>)` must not list the project. A listing that
  fails is an error that says the removal could not be verified.
- `mm_pull()` and `mm_status()` move from bare `system2()` to `mm_run(dir = path, merge = TRUE,
  error = FALSE)`, so they go through the one runner and the fake (`mm_download()` still calls
  `system2()` itself).
- Bump: **minor** (`Bump: minor` in the PR body): five functions now raise where they reported
  success, `mm_share()` gains a role, `mm_collaborators()` drops duplicate rows.

## Phase 1: The fake Mergin covers the five commands
- [x] `helper-mergin_fake.R`: read `.mergin/mergin.json` only for project-dir commands (today it is
      read unconditionally, so `remove`/`share-add` from a non-project cwd would crash the fake)
- [x] Fake CLI `pull` modes: `ok`, `uptodate`, `error`, `login`, `invalid`, `unfinished`, `silent`
      (prints `Done`, moves nothing), `crash` (exit 139)
- [x] Fake CLI `status` modes: `ok` (headings), `error`, `login`, `invalid`, `unhandled`
- [x] Fake CLI `remove` modes: `ok` (drops from state `projects`), `error`, `login`, `silent`
- [x] Fake CLI `share-add` modes: `ok` (writes state `access`), `login`, `traceback` (exit 1), `silent`
- [x] Fake helper `collaborators` (from state `access`, `editors` key optional) and `projects-list`
      (from state `projects`); `helper_down` covers both
- [x] Existing push/sync tests still pass unchanged

## Phase 2: `mm_pull()` judged by version, log and unfinished state
- [x] Tests first (`tests/testthat/test-mm_pull.R`): ok and up-to-date pass; each exit-0 failure
      string, `silent`, unfinished, crash and server-unreachable-before each error
- [x] Implement in `R/mm.R`; roxygen says what is checked and that a failure is an error

## Phase 3: `mm_status()` judged by its headings
- [x] Tests first (`test-mm_status.R`): ok returns the lines; each failure string errors with output
- [x] Implement; roxygen

## Phase 4: `mm_collaborators()` through the helper
- [x] `cmd_collaborators` in `inst/python/scripts/mergin_history.py` + argparse entry
- [x] Python driver test with a fake client (pattern of `test-mm_pyfiles.R`): the access lists pass
      through; the highest role is computed in R only (review G5)
- [x] R: parse JSON to `project`, `user`, `permissions`, one row per user, highest role; remove
      `mm_parse_share()` and its two tests; fake-driven tests incl. helper failure is an error
- [x] `mm_collaborators(namespace =)` unchanged in shape

## Phase 4b: Review corrections (review-plan.md)
- [x] `build_client()` passes `MERGIN_URL` to the client, as the CLI does (B1); driver test
- [x] `mm_pull()`: require `Done` or `Project is up to date` (G2, fake mode `token`); a moved
      version needs `pull finished -- at version <post_local>` in the log, `pull cancelled` is a
      failure (G1); refuse before pulling when the server is behind local (G8); return without
      `mm_run()`'s attributes (G7)
- [x] Names must be `namespace/project` with one slash in `mm_remove()`, `mm_share()`,
      `mm_collaborators()` (G3)

## Phase 5: `mm_share()` verified, and `editor`
- [x] Tests first (`test-mm_share.R`): ok, already-higher (warns), login exit 0 (errors), traceback
      exit 1 (errors), silent (errors), `editor` accepted, a check that cannot be read says the
      share is unverified (G6), username compared case-insensitively (A2)
- [x] Implement; roxygen documents `editor` (servers 2024.4.0+) and the check

## Phase 5b: Live probe of remove and the listing, before Phase 6 (review O1)
- [x] With the existing CLI and helper: `mergin create` a scratch project `mm_probe_<yyyymmddHHMM>`,
      `mergin remove` it, then `projects-list`: is a project scheduled for deletion still listed?

## Phase 6: `mm_remove()` verified by the listing
- [x] Tests first (`test-mm_remove.R`): ok, each exit-0 failure (incl. `unhandled`, `Missing
      authorization data`), silent (still listed), a name never listed with `Error:` 404, listing
      fails; success also needs `Remote project removed` and no failure line (G3)
- [x] Implement; roxygen

## Phase 7: Live probe against a scratch project in the owned workspace
- [x] `mm_create()` a scratch project `mm_probe_<yyyymmddHHMM>`, `mm_download()` it twice; push a
      file from one copy and `mm_pull()` the other (a real pull); then live
      `mm_status()`, `mm_pull()` (up to date), `mm_collaborators()` (compare with `mergin share`),
      `mm_remove()`; confirm `mm_list()` stops listing a project scheduled for deletion. If the
      listing still shows it, judge removal by a field the listing carries for it and record that
- [x] `mm_share()` live only granting the probe's own login `reader` (nobody gains access): the
      grant appears in the lists the check reads (changed from "no `mm_share()` live")

## Phase 8: Docs
- [ ] `CLAUDE.md` client rules (and the fake-Mergin bullet: every wrapper): drop "a pull, remove, status, share and collaborators read still
      trust the exit code"; the `system2()` bullet no longer names `mm_status()`/`mm_pull()`
- [ ] `research/mergin_client_behaviour.md`: correct `Unhandled exception!` (exits 0, A3); section on pull/status/remove/share/share-add exits,
      the unfinished-pull `Done`, the old-server reader duplication; `**Verified:**` line updated
- [ ] `NEWS.md` bullet under a development heading (no version change): eight CLI call sites,
      the four functions that now need the helper's Python (A1), `MERGIN_URL` (B1)
- [ ] `vignettes/getting-started.Rmd`: pull, status, remove, share checked; `editor`
- [ ] `mm_collaborators()` roxygen: the lists are project-level grants, not workspace-inherited roles
      (probe finding, findings.md)
- [ ] `devtools::document()`, `lintr` per-file diff against `origin/main`, `pkgdown::check_pkgdown()`
- [ ] Edit #4's body: `## Plan` / `## Decisions` from this plan, incl. the share-add exit-1 correction

## Validation
- [ ] `devtools::test()` passes (with `NOT_CRAN=true` for any single-file rerun)
- [ ] `/code-check branch` clean (three-round floor)
- [ ] Restore-the-bug: each new verdict's test goes red with the check removed
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive`, then `/gh-pr-push` with `Bump: minor`

