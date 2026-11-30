# Findings — Judge every mergin CLI call by its effect, not the exit code (#4)

## Issue context

**If we do it:** every call to the `mergin` CLI is judged by what it did, as a create, download, push or sync already is. **If we never do:** `mm_pull()`, `mm_remove()`, `mm_share()`, `mm_status()` and `mm_collaborators()` can report success, or an empty answer, for an operation that did not take place.

## Problem

mm calls the `mergin` CLI from nine places. Four judge the result by its effect on disk or on the server: `mm_create()`, `mm_download()`, `mm_push()` and `mm_sync()`. The other five treat a zero exit as success, through `attr(result, "status")` or `mm_run()`, which raises only on a non-zero exit:

| function | CLI command | what a failed call returns |
|---|---|---|
| `mm_pull()` | `pull` | "Pulled changes" |
| `mm_remove()` | `remove` | "Mergin project removed" |
| `mm_share()` | `share-add` | "Shared ..." (in mergin-client 0.14.2, a failed login prints "Unable to log in" and `share_add` returns, exit 0) |
| `mm_status()` | `status` | the CLI's error text as if it were status |
| `mm_collaborators()` | `share` | an empty tibble, which reads as "no collaborators" |

The CLI exits 0 on most failures it handles (`Error: `, `Invalid project directory`, `Cancelling...`, `Unable to log in`).

## Proposed

- `mm_pull()`: the local version in `.mergin/mergin.json` is at least the server's version read just before the call, and the client log carries no failure line from this call; the shape `mm_sync()` uses.
- `mm_remove()`: the project is absent from `mm_list()` for its workspace afterwards.
- `mm_share()`: the user appears in `mm_collaborators()` with the role asked for.
- `mm_share()` also accepts `editor`. mergin-client 0.14.2's project roles are `reader`, `editor`, `writer` and `owner` (`ProjectRole`), and `add_user_permissions_to_project()` grants `editor` on servers at 2024.4.0 or later and refuses it on older ones; `mm_share()`'s `match.arg()` allows only the other three. `mm_collaborators()` already parses `editor`. The role check above is what catches a refused `editor` on an older server, which the CLI may report with exit 0.
- `mm_status()` and `mm_collaborators()`: refuse output carrying a known failure line, or read through the Python helper and its JSON instead.
- Tests against the fake Mergin for each exit-0 failure string.

## Live probe of remove and the listing (2026-11-29, before Phase 6)

Scratch project created in the owned workspace with `mm_create()` at 23:54Z, then the raw CLI and helper, mergin-client 0.14.2 against the public server; the probe script was a one-off and is not committed.

- Listed by `projects-list` before `mergin remove`; not listed straight after, though `delete_project()` only schedules the deletion. So the listing is a sound verdict for `mm_remove()`.
- `mergin remove` on success prints `Remote project removed`, exit 0.
- `mergin remove` of the same name again, and of a name that never existed, prints `Error: Detail: The requested URL was not found on the server...`, `HTTP Error: 404`, exit 0. The listing alone would call both "removed" (review G3, confirmed live).
- The new project's access lists are all empty (`owners`, `writers`, `editors`, `readers`), and `mergin share` printed nothing: on a workspace project the v1 access lists hold project-level grants only, not roles inherited from the workspace (the creator is the workspace owner and is not listed). `mm_collaborators()` has always meant project-level grants; its roxygen should say so.

## Live run of the finished functions (2026-11-29, 23:56Z)

A second scratch project in the owned workspace, downloaded twice (A, B), on this branch:

- `mm_status(A)`: the three heading lines, no failure; passed.
- `mm_pull(A)` with nothing new: CLI printed `Project is up to date`; passed at v1.
- `mm_push(B)` of an added file landed v2; `mm_pull(A)` then printed `""` and `Done` (the progress bar leaves an empty line), and this call's log slice ended `--- pull finished -- at version v2`; passed at v2. So the success-line pattern and the finished-line check both hold on a real pull.
- `mm_collaborators()`: zero rows before a grant (project-level lists empty, as in the first probe).
- `mm_share(<own login>, "reader")` (the only login granted, so nobody gained access): passed, and `mm_collaborators()` then listed that login as `reader`, matching `mergin share`. So a share-add grant does appear in the lists the check reads.
- `mm_remove()`: passed; a second `mm_remove()` of the same name errored with the CLI's 404 output; the project was no longer listed.

## Restore-the-bug table (2026-11-29, in a separate worktree at 74d496f)

Each check removed alone, its test file run (`NOT_CRAN=true`); every row went red with no skips:
pull success line, unfinished state, version against the server, finished log line, server behind, server unreadable; status headings; remove success+failure line (as a pair), listing, unverifiable listing; share rank, higher-role warning, case-insensitive match, unverifiable grant; collaborators one row per user; one-slash names; helper `MERGIN_URL`.

Not mutated alone: the failure-line regex in `mm_pull()` and above `mm_status()`'s headings. Every failure the client produces also lacks the success line or the headings, so those two checks are defence in depth with no scenario of their own; the remove pair is mutated together for the same reason.

## Errors Encountered

| Error | Resolution |
|-------|------------|
