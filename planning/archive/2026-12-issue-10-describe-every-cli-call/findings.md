# Findings — Say in DESCRIPTION and the README that every CLI call is judged by its effect (#10)

## Issue context

**If we do it:** the package's own description says what it does. **If we never do:** DESCRIPTION and the README tell a reader that only a create, download, push or sync is checked by its effect, though since 0.2.0 every `mergin` CLI call is.

## Problem

0.2.0 (#4) made `mm_pull()`, `mm_status()`, `mm_remove()`, `mm_share()` and `mm_collaborators()` judge their result by its effect. Two shipped texts still name only the first four calls:

- `DESCRIPTION` line 17: "judges a create, download, push or sync by its effect on disk or on the server rather than by the client's exit code."
- `README.md` line 14: "so mm judges a create, download, push or sync by what it left on disk or on …"

## Proposed

Reword both to cover every CLI call (and say collaborators are read through the bundled helper), keeping the README tagline, DESCRIPTION's Title and Description and the GitHub About in step as `readme.md` asks.

## CLI call sites (origin/main d3e2593)

`R/mm.R`: `mm_run()` with `create` (mm_create), `remove` (mm_remove), `status` (mm_status), `pull` (mm_pull), `push` (mm_push), `sync` (mm_sync), `share-add` (mm_share); a direct `system2()` for `download` (mm_download). `mm_healthcheck()` finds the CLI but runs only Python. `mm_collaborators()` goes through the helper (`mm_py_json`).

## Errors Encountered

| Error | Resolution |
|-------|------------|
