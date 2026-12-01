# Task: Say in DESCRIPTION and the README that every CLI call is judged by its effect (#10)

0.2.0 (#4) made `mm_pull()`, `mm_status()`, `mm_remove()`, `mm_share()` and `mm_collaborators()` judge their result by its effect. Two shipped texts still name only the first four calls:

- `DESCRIPTION` line 17: "judges a create, download, push or sync by its effect on disk or on the server rather than by the client's exit code."
- `README.md` line 14: "so mm judges a create, download, push or sync by what it left on disk or on …"

**What the code does (measured in `R/mm.R` on origin/main d3e2593).** The CLI subcommands mm runs are `create`, `download`, `remove`, `status`, `pull`, `push`, `sync` and `share-add`. That covers `mm_create`, `mm_download`, `mm_remove`, `mm_status`, `mm_pull`, `mm_push`, `mm_sync` and `mm_share`, and NEWS 0.2.0 records that each one is judged by its effect. `mm_collaborators()` reads the access lists through the bundled Python helper and no longer calls the CLI. `mm_healthcheck()` only locates the CLI and never runs it. So "every call to the client" holds for every member.

## Decided at the gate

Plan approved by the owner, 2026-12-01.

- **Mechanism, decided:** the Title and the GitHub About stay as they are. Both are the tagline ("Sync, version history and file reads for Mergin Maps projects"), which says nothing about how calls are judged, so they are already in step. Only the Description and the README opening change, together.
- **Mechanism, decided:** add a NEWS bullet under a new `# mm (development version)` heading, as before the 0.2.0 release. Leave the version alone; the PR body carries `Bump: patch`.
- Historical NEWS entries (0.1.0's "create, download, push or sync") stay as written. They were true when released.

## Phase 1: Reword DESCRIPTION and README together

- [x] `DESCRIPTION` Description: replace "and judges a create, download, push or sync by its effect on disk or on the server rather than by the client's exit code" with wording close to: "and judges every call to the client by its effect on disk or on the server rather than by its exit code, reading collaborators through a bundled 'Python' helper."
- [x] `README.md` opening (line 13-15): replace "so mm judges a create, download, push or sync by what it left on disk or on the server" with wording close to: "so mm judges every call it makes to the client by what it left on disk or on the server, and reads collaborators through a bundled Python helper". Keep the closing clause "a sync that did not land is an error, not a green line."
- [x] `NEWS.md`: new `# mm (development version)` heading with one bullet: the description and README now say every CLI call is judged by its effect (#10).
- [x] Grep shipped text (`DESCRIPTION`, `README.md`, `vignettes/`, `R/` roxygen, `man/`) for any remaining "create, download, push or sync" outside the historical NEWS entries.

## Phase 2: Review and ship

- [x] `/code-check` on the diff (three-round floor)
- [x] `/planning-archive`, then `/gh-pr-push` with `Bump: patch`

## Validation

- [x] Tests pass (no code change, so `devtools::test()` must give the same result as on main)
- [x] `/code-check` clean
- [x] PWF checkboxes match landed work
- [x] `/planning-archive` on completion

How each change is proved:
- `Rscript -e 'desc::desc_get("Description")'` (or `read.dcf`) parses, and the text reads as intended.
- `Rscript -e 'devtools::check(document = FALSE)'`, grepping for notes on the DESCRIPTION (quoting of 'Python'/'Mergin Maps' is checked there).
- `Rscript -e 'pkgdown::check_pkgdown()'` passes.
- The claim "every call" is re-checked against `grep -n "mm_run(\|system2(" R/mm.R`: each CLI call site has an effect check after it.
