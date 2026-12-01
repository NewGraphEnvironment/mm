# Code check, round 2: #10 (DESCRIPTION, README, NEWS, mm-package.Rd)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows skipped), plus
  "Documentation Staleness". The other headings under `## Rules that stand alone`,
  `## Security` and `## Spreadsheets and PDFs` were not read (none names a tool or pattern
  this prose-only diff uses).
- code-check-r.md: read "`R CMD build` ships every top-level directory not in
  `.Rbuildignore`" (the diff adds files under `planning/`). All other headings unread.
- code-check-shell.md: no headings read; all unread (the diff runs no shell).
- code-check-spatial.md: no headings read; all unread (no spatial code).

## Sentences the diff wrote or changed, and what each was checked against

1. DESCRIPTION / Rd: "never takes the client's exit code as the verdict". Every CLI call
   site in `R/mm.R` (eight, found by `grep 'mm_bin()\|mm_run(\|system2('`): `create`
   (L80), `remove` (L173), `share-add` (L2198) run with `error = TRUE`, so a non-zero exit
   raises, and an exit 0 is not accepted alone (scaffold, listing, grant read-back follow).
   `status` (L238), `pull` (L329), `sync` (L867) raise on non-zero and need more on zero.
   `push` (L751) sends a non-zero exit through the same server check. `download` (L511)
   ignores the exit for the verdict and lets `mergin.json` on disk decide, warning on a
   non-zero exit with a complete copy. Holds for all eight.
2. "each call is judged by its effect on disk or on the server, or, for a status, by the
   headings of the report the client printed". create: `.mergin/` scaffold on disk (plus a
   stable stdout prefix). remove: project absent from `mm_list()`. pull: local version
   against the server version read before. push: the client's `push finished - new project
   version vN` line in this call's slice of `.mergin/client-log.txt` (written after the
   server created the version and `mergin.json` was updated, per
   `research/mergin_client_behaviour.md`), else `mm_push_verify()` against the server.
   sync: local changes left, server version and author. download: `mergin.json` on disk.
   share-add: grant read back through the helper. status: headings, no failure line above
   them, exit 0, the named exception. `mm_healthcheck()` only locates the CLI; its
   `system2()` calls run the helper's Python. Holds. (Push's happy path rests on a client
   log line on disk rather than a server read; that was already claimed by the old text
   and the line is ordered after the effect, so it is not a new or false claim.)
3. "Collaborators are read through a bundled 'Python' helper." `mm_collaborators()`
   (L2080) calls `mm_py_json(c("collaborators", ...))`, which runs
   `inst/python/scripts/mergin_history.py` via `system.file()`; that script is tracked and
   not in `.Rbuildignore`. Holds.
4. README: the same three claims in prose, plus the kept "a sync that did not land is an
   error, not a green line". Consistent with DESCRIPTION.
5. NEWS: "as has been true since 0.2.0". `git diff --stat v0.2.0 HEAD -- R/ inst/` is
   empty, so the code described is the 0.2.0 code. Holds. "for a status, by the report's
   headings" matches DESCRIPTION and README.

## Validity

- `read.dcf()` parses DESCRIPTION; `tools:::.check_package_description()` reports nothing.
- The Description, whitespace-collapsed, is character-identical to the Rd description line
  (679 characters each, no differing position).
- `# mm (development version)` is a heading form R's news reader and pkgdown accept.
- `planning/` is in `.Rbuildignore`, so the new planning files do not ship.
- No private host, path, credential or client named in the changed or added files.

## Clean

No issues found.

index, diff and changed files read from file
