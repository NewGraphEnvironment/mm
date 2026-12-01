# Code check, round 5: #10 (DESCRIPTION, README, NEWS, mm-package.Rd)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows skipped). The
  other 25 headings (`## Rules that stand alone`, `## Security`, `## Spreadsheets and PDFs`)
  were not read: none names a tool or pattern this prose-only diff uses.
- code-check-r.md: no heading read; 134 unread. None of its index lines names a tool, shape
  or pattern this diff uses (DESCRIPTION, README and NEWS prose, a roxygen-built Rd). The
  added `planning/` files are covered by `^planning$` in `.Rbuildignore`, checked directly.
- code-check-shell.md: no heading read; 76 unread (the diff runs no shell).
- code-check-spatial.md: no heading read; 99 unread (no spatial code).

## How the populations were built

- **`mergin` commands.** `grep -n 'mm_bin()\|mm_run(\|system2(' R/*.R` at 90d9181: `mm_run(mm_bin(), …)`
  with `create` (R/mm.R:80), `remove` (:173), `status` (:238), `pull` (:329), `push` (:751),
  `sync` (:867), `share-add` (:2198), and a direct `system2()` for `download` (:511).
  `mm_healthcheck()` only resolves `mm_bin()` (:1785); its `system2()` calls (:1797, :1827)
  run the helper's Python. `mm_run()` (:2261) is the one subprocess wrapper; `mm_py_run()`
  (:2303) passes it `mm_py_bin()` and `inst/python/scripts/mergin_history.py`, never
  `mm_bin()`. R/mm_python.R starts no process.
- **The helper never runs the CLI.** `mergin_history.py` imports `argparse, json, os, shutil,
  sqlite3, sys, tempfile`, `mergin.MerginClient` and `pygeodiff.GeoDiff`; no `subprocess`,
  `os.system` or `Popen`; its one `shutil` call is `shutil.copy` (:160). It is tracked
  (`git ls-files inst/python`) and only `^inst/python/\.venv$` is build-ignored, so it ships:
  "bundled" holds.
- **Exported reads** (all 21 exports in NAMESPACE minus the 8 command wrappers and
  `mm_healthcheck`): classified by reading each body.
- **Code unchanged since 0.2.0:** `git diff --stat v0.2.0 HEAD -- R/ inst/ vignettes/` is
  empty (tag v0.2.0 resolves to 2980ecf).

## Per exported read: helper, CLI or local only

| export | file:line | how it reads | runs the CLI? | covered by the helper sentence as |
|---|---|---|---|---|
| `mm_history` | R/mm.R:1505, :1516 | `mm_py_run(c("versions", …))` | no | version history |
| `mm_changeset` | :1615, :1625 | `mm_py_run(c("changeset", …))` | no | changesets |
| `mm_list` | :2474, :2480 | `mm_py_json(c("projects-list", …))`; default workspace via `mm_workspaces()` | no | listings |
| `mm_workspaces` | :2354, :2355 | `mm_py_json("workspaces", …)` | no | listings |
| `mm_files` | :2558, :2566 | `mm_py_json(c("project-files", …))` | no | listings |
| `mm_conflicts` | :2659, :2663 | `mm_files()` (helper), then a regex over the server listing | no | listings (a filter of one) |
| `mm_file_get` | :2748, :2769, :2780 | `mm_files()` then `mm_download_file()` -> `mm_py_run(c("download-file", …))` (:1951); rebuilt check uses `changeset`/`versions` through `mm_py_json` and RSQLite on the downloaded copies | no | single files |
| `mm_collaborators` | :2080, :2118 | `mm_py_json(c("collaborators", …))`; namespace form via `mm_list()` (helper) | no | collaborators |
| `mm_diff` | :1896 | `mm_resolve_version()` (`versions`, helper, :1979), two `mm_download_file()`, `mm_py_run(c("diff-local", …))` | no | not named; the sentence is not exhaustive and the Description's capability list does not name diffs either, so nothing is implied about it |
| `mm_workspace_usage` | :2421, :2434 | `mm_workspaces()` then `mm_py_json(c("workspace-usage", …))` | no | not named (arguably a listing); nothing false implied |
| `mm_local_version` | :1308 | reads local `.mergin/mergin.json` only | no | not named; it is a read of a local copy, not of version history, changesets, listings, a server file or collaborators, so the sentence says nothing about it |
| `mm_project_name` | :1264 | reads local `.mergin/mergin.json` only | no | not named; as above |

Every named member reads through the helper and none runs `mm_bin()`, so "instead of the
command-line client" holds for each. The two local-only reads are outside every named
category and the sentence makes no universal claim, so it implies nothing false about them.

## Enumeration of every sentence the branch wrote or changed, and each copy

| # | file:line | sentence | scope (reader of that file alone) | predicate | evidence | verdict |
|---|---|---|---|---|---|---|
| 1 | DESCRIPTION:16-17 | "Wraps the 'mergin' command-line client and its 'Python' library." | the package | wraps both | `mm_bin()` (:9) runs the CLI; the helper imports `mergin.MerginClient` | holds |
| 2 | DESCRIPTION:17-18 | "The exit code of a 'mergin' command is never taken as the verdict" | the 8 `mergin` commands | exit 0 never accepted alone | create/remove/share-add `error = TRUE` plus scaffold, listing, grant read-back; status/pull/sync raise on non-zero and need more on zero; push routes non-zero through the server check; download decides by `mergin.json` (rounds 2-4 tables; code unchanged) | holds |
| 3 | DESCRIPTION:18-20 | "each command is judged by its effect on disk or on the server, or, for a status, by the headings of the report it printed." | the 8 commands | disk/server effect; status by headings | as row 2; status :245-251 | holds (create and push accepted) |
| 4 | DESCRIPTION:20-22 | "Version history, changesets, listings, single files and collaborators are read through a bundled 'Python' helper instead of the command-line client." | the named reads | each via the shipped helper, none via the CLI | per-export table above | holds |
| 5 | man/mm-package.Rd:11 | rows 1-4, same text | same | same | whitespace-collapsed Description is character-identical to the Rd line (777 chars each, no differing position) | holds |
| 6 | README.md:13-15 | "The `mergin` command-line client exits 0 when several operations fail, so mm never takes its exit code as the verdict: a sync that did not land is an error, not a green line." | the CLI | as row 2; a failed sync raises | as row 2; sync :888-937 | holds |
| 7 | README.md:15-16 | "Each `mergin` command is judged by what it left on disk or on the server, or, for a status, by the headings of the report it printed." | the 8 commands (scoped by its own words) | as row 3 | as row 3 | holds |
| 8 | README.md:16-18 | "Version history, changesets, listings, single files and collaborators are read through a bundled Python helper instead of the command-line client." | the named reads; in this paragraph "see which version changed what … whether it came from the mobile app" = history/changesets, "read one file … at a given version" = single files | as row 4 | per-export table above | holds; with it the paragraph's reads are no longer left under row 7 (round 4's finding closed) |
| 9 | NEWS.md:3-5 | "The package description and the README now say that no `mergin` CLI call is judged by its exit code, as has been true since 0.2.0" | the 8 commands; what both texts say | both say it; true since v0.2.0 | rows 2, 6; empty `git diff v0.2.0 HEAD -- R/ inst/ vignettes/` | holds |
| 10 | NEWS.md:5 | "each is judged by its effect, or, for a status, by the report's headings." | the 8 commands | loose "effect", status named | as row 3 | holds |
| 11 | NEWS.md:5-7 | "They also say that version history, changesets, listings, single files and collaborators are read through the bundled helper (#10)." | DESCRIPTION, README | both say it | rows 4, 8 | holds |
| 12 | vignettes/getting-started.Rmd:23-25 | wraps the "command-line client and Python library" | the package | as row 1 | as row 1 | holds (copy, unchanged) |
| 13 | vignettes/getting-started.Rmd:29-30 | "mm calls two things …: the `mergin` command and a Python interpreter that can import `mergin`" | the package | two binaries | `mm_bin()`, `mm_py_bin()` | holds (copy, unchanged) |
| 14 | vignettes/getting-started.Rmd:89, 109, 127 | grant read back; a status without headings is an error; sync's checks instead of the exit code | share-add, status, sync | per call | :2206-2221, :245-251, :888-937 | holds (copies, unchanged) |
| 15 | R/mm.R:1454, :1488, :1593, :2053 roxygen (man pages) | history, changeset, collaborators read "through the bundled helper" | one function each | via helper | per-export table | holds (copies, unchanged) |
| 16 | NEWS 0.2.0 collaborators bullet | "`mm_collaborators()` reads the access lists through the bundled helper" | one function | via helper | :2118 | holds (historical, not assessed for change) |

NEWS 0.1.0 and 0.2.0 entries otherwise: historical, left as released (not assessed).

## Clean

No issues found. Every row holds; no member of the helper sentence runs the CLI, and the
local-only reads (`mm_local_version`, `mm_project_name`) fall outside every category it names.

index, diff and changed files read from file
