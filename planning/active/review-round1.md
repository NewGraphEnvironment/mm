# Code check, round 1: #10 (DESCRIPTION, README, NEWS, mm-package.Rd)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (tables skipped), plus
  "Documentation Staleness" under `## Rules that stand alone`. The other headings under
  `## Rules that stand alone`, `## Security` and `## Spreadsheets and PDFs` were not read
  (none names a tool or pattern this prose-only diff uses).
- code-check-r.md: no headings read in full; none of its index lines names a tool, shape or
  pattern this diff uses (DESCRIPTION prose, README prose, a NEWS heading, a roxygen-built
  Rd). All headings unread.
- code-check-shell.md: no headings read; all unread (the diff runs no shell).
- code-check-spatial.md: no headings read; all unread (no spatial code).

## What was verified against the code

- Every place the package starts the `mergin` CLI in `R/mm.R`: `mm_run()` with `create`
  (mm_create, L80), `remove` (mm_remove, L173), `status` (mm_status, L238), `pull`
  (mm_pull, L329), `push` (mm_push, L751), `sync` (mm_sync, L867), `share-add` (mm_share,
  L2198), and a direct `system2()` for `download` (mm_download, L511). Each is followed by
  a check: `.mergin/` scaffold on disk (create); the project gone from `mm_list()` (remove);
  local version against the server version read before the call (pull); `mm_push_verify()`
  against the server (push); remaining changes, server version and author (sync);
  `mergin.json` on disk (download); the grant read back through `mm_collaborators()` (share).
- `mm_healthcheck()` (L1760) only resolves the CLI path; its two `system2()` calls run the
  helper's Python, never the CLI. No exported function runs the CLI without a check.
- `mm_collaborators()` (L2080) reads through `mm_py_json(c("collaborators", ...))`, the
  helper, and the helper (`inst/python/scripts/mergin_history.py`) never shells out to the
  CLI. `inst/python/scripts` is not in `.Rbuildignore`, so "bundled" holds.
- DESCRIPTION parses with `read.dcf()`; `tools:::.check_package_description()` returns no
  problems. Software names are single-quoted. `man/mm-package.Rd` matches the new
  Description word for word. `# mm (development version)` is the heading form R's news
  reader and pkgdown accept. Title and the GitHub About are unchanged tagline text and still
  agree with the README tagline.

## Findings

- **[severity: bug]** DESCRIPTION:17-18, man/mm-package.Rd:11, README.md:14-16 — the new
  universal claim does not hold for one member. "judges every call to the client by its
  effect on disk or on the server" (README: "by what it left on disk or on the server")
  is false for `mm_status()` (R/mm.R:238-252): `mergin status` changes nothing, and the
  verdict is the CLI's printed report, which must carry its `### Server changes:` and
  `### Local changes:` headings with no failure line above them, plus a zero exit status.
  Nothing on disk or on the server is consulted. The repo's own rule states this carve-out
  ("a status report by its headings"), and the README's new next sentence ("not from the
  client's printed output") sharpens the contrast, so a reader comes away believing no
  verdict rests on printed output when `mm_status()`'s rests on nothing else. The other
  seven CLI calls do have a disk or server check (above). A wording that holds for all
  eight: "judges every call to the client by what it did, on disk or on the server, or, for
  a status, by the report's headings, rather than by its exit code", or drop "on disk or on
  the server" and say "by its effect rather than by its exit code" as NEWS 0.2.0 does. The
  same edit goes in all three files (and the Rd is regenerated).
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

index, diff and changed files read from file
