# Code check, round 4: #10 (DESCRIPTION, README, NEWS, mm-package.Rd)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows and evidence
  blocks skipped). No heading under `## Rules that stand alone`, `## Security` or
  `## Spreadsheets and PDFs` read: none names a tool or pattern this prose-only diff uses.
- code-check-r.md: no heading read in full; none of its index lines names a tool, shape or
  pattern this diff uses (DESCRIPTION, README and NEWS prose, a roxygen-built Rd; the added
  `planning/` files are covered by `^planning$` in `.Rbuildignore`, checked directly). All
  headings unread.
- code-check-shell.md: no headings read; all unread (the diff runs no shell).
- code-check-spatial.md: no headings read; all unread (no spatial code).

## How the population was built

Every `mergin` CLI invocation, found by `grep -n 'mm_run(\|system2(\|mm_bin()' R/*.R` and
confirmed by reading each caller: `mm_run(mm_bin(), …)` with `create` (R/mm.R:80),
`remove` (:173), `status` (:238), `pull` (:329), `push` (:751), `sync` (:867), `share-add`
(:2198), and a direct `system2()` for `download` (:511). `mm_healthcheck()` only resolves
`mm_bin()` (:1785); its `system2()` calls (:1797, :1827) run the helper's Python. The helper
(`inst/python/scripts/mergin_history.py`) has no `subprocess`/`os.system`, so it never runs
the CLI. R/mm_python.R starts no process. `git diff --stat v0.2.0 HEAD -- R/ inst/
vignettes/` is empty, so the code is the 0.2.0 code.

Helper (library) reads, for scope questions: `mm_history` (:1516), `mm_changeset` (:1625),
`mm_diff` (:1930), `mm_download_file`/`mm_file_get` (:1952), `mm_resolve_version` (:1979),
`mm_collaborators` (:2118), `mm_workspaces` (:2355), `mm_workspace_usage` (:2434), `mm_list`
(:2480), `mm_files` (:2566), `mm_conflicts`/`mm_rebuilt_check` (:2854, :2874). Each is
judged by the helper's exit status (`mm_py_run()`, `error = TRUE`) and its JSON parsing
(`mm_py_json()` :2319, or `fromJSON()` directly), not by an effect.

## Per-command evidence

| command | exit status handling | verdict | effect on disk or server |
|---|---|---|---|
| create (:80, :104) | `error = TRUE`: non-zero raises; zero not accepted alone | `Created project <name>` and `.mergin/` scaffold | yes (scaffold; accepted) |
| remove (:173) | `error = TRUE` | `Remote project removed`, no failure line, absent from `mm_list()` | yes (server listing) |
| status (:238) | `error = FALSE`; non-zero raises in the verdict | both headings, no failure line above the first | no: the named exception |
| pull (:329) | `error = FALSE`; non-zero raises | `Done`/up to date, log, local version >= server version read before, no unfinished pull, `pull finished` logged | yes |
| download (:511) | ignored for the verdict; non-zero with a complete copy warns | `mergin.json` at the pinned version, every listed file present at its size | yes |
| push (:751) | `error = FALSE`; non-zero goes through the server check | client-log `push finished` line, else `mm_push_verify()` (local metadata, server versions) | yes (accepted) |
| sync (:867) | `error = FALSE`; non-zero raises after diagnosis | success line, no local changes left, server version >= local, last pushed version = local, author = user | yes |
| share-add (:2198) | `error = TRUE` | grant read back through `mm_collaborators()` | yes (server access lists) |

## Enumeration of the sentences the branch wrote or changed, and each copy

| # | file:line | sentence | scope (as a reader of that file alone takes it) | predicate | evidence | verdict |
|---|---|---|---|---|---|---|
| 1 | DESCRIPTION:17 | "Wraps the 'mergin' command-line client and its 'Python' library." | the package | wraps both | `mm_bin()` (:9) runs the CLI; the helper imports the library | holds |
| 2 | DESCRIPTION:17-19 | "The exit code of a 'mergin' command is never taken as the verdict" | the 8 CLI commands | a zero exit never accepted alone | table above: every success path needs more than exit 0; a non-zero exit is a failure signal at most (accepted) | holds |
| 3 | DESCRIPTION:19-21 | "each command is judged by its effect on disk or on the server, or, for a status, by the headings of the report it printed" | the 8 CLI commands ("each command" refers back to "a 'mergin' command") | disk/server effect; status by headings | table above; status at :245-251 | holds. "it" = the command, "a status" = a status command: antecedents clear within the sentence |
| 4 | DESCRIPTION:21 | "Collaborators are read through a bundled 'Python' helper." | `mm_collaborators()` | via the shipped helper | :2118 `mm_py_json(c("collaborators", …))` -> `inst/python/scripts/mergin_history.py` (shipped; only `inst/python/.venv` build-ignored) | holds |
| 5 | man/mm-package.Rd:11 | same text as 1-4 | same | same | word for word the DESCRIPTION Description | holds |
| 6 | README.md:13-15 | "The `mergin` command-line client exits 0 when several operations fail, so mm never takes its exit code as the verdict: a sync that did not land is an error, not a green line." | the CLI | as 2; sync raises | as 2; sync :888-895, :907-937 | holds |
| 7 | README.md:15-16 | "Each call is judged by what it left on disk or on the server, or, for a status, by the headings of the report the client printed." | unscoped "Each call"; the paragraph's calls are the operations it just listed (sync, see which version changed what and which client pushed it, read one file at a version), and the README never says those reads bypass the CLI | disk/server effect; status by headings | sync holds; "see which version changed what" is `mm_history`/`mm_changeset` (:1516, :1625), judged by helper exit status and JSON, leaving nothing on disk or server | **false** for the reads (see finding) |
| 8 | README.md:16-17 | "Collaborators are read through a bundled Python helper." | `mm_collaborators()` | via the helper | as 4 | holds literally; it names collaborators as the one helper path, which widens row 7 |
| 9 | NEWS.md:3-4 | "The package description and the README now say that no `mergin` CLI call is judged by its exit code, as has been true since 0.2.0" | the 8 CLI commands; what DESCRIPTION/README now say | both texts say it; true since v0.2.0 | rows 2, 6; empty `git diff v0.2.0 HEAD -- R/ inst/` | holds |
| 10 | NEWS.md:4-5 | "each is judged by its effect, or, for a status, by the report's headings" | the 8 CLI commands | loose "effect" | table above | holds |
| 11 | NEWS.md:5-6 | "They also say that collaborators are read through the bundled helper (#10)." | DESCRIPTION, README | both say it | rows 4, 8 | holds |
| 12 | vignettes/getting-started.Rmd:89 | the client exits 0 when a grant fails, so the grant is read back | share-add | grant read back | :2206-2221 | holds (copy, unchanged) |
| 13 | vignettes/getting-started.Rmd:109 | a status the client could not compute still exits 0 (so headings are required) | status | headings | :245-251 | holds (copy, unchanged) |
| 14 | vignettes/getting-started.Rmd:127 | sync's checks instead of the exit code | sync | four checks | :888-937 | holds (copy, unchanged) |
| 15 | man/mm_pull, mm_push, mm_sync, mm_download, mm_remove, mm_status, mm_share, mm_collaborators .Rd | per-call "exits 0 … so … checked" statements | one call each | as in the table | each matches its body (unchanged since v0.2.0) | holds |

NEWS 0.1.0 and 0.2.0 entries: historical, left as released (not assessed).

## Findings

- **[severity: fragile]** README.md:15-17 — "Each call is judged by what it left on disk or
  on the server, or, for a status, by the headings of the report the client printed.
  Collaborators are read through a bundled Python helper." Round 3's mechanism, still open in
  the README after it was closed in DESCRIPTION: the population of "each call" is not fixed by
  the text. DESCRIPTION now says "each 'mergin' command"; the README still says "Each call".
  The same paragraph has just listed what a script can do with mm: sync, "see which version
  changed what and whether it came from the mobile app, the QGIS plugin or another script",
  and read one file at a version. The README never tells the reader that the reads go through
  a different path from the CLI ("mm calls Lutra Consulting's mergin-client" under
  Installation covers both). The next sentence then names collaborators as the one thing read
  through the helper, which implies everything else goes through the client and so falls under
  "Each call". Read that way the sentence covers `mm_history()` (R/mm.R:1516) and
  `mm_changeset()` (:1625), and also `mm_list()`, `mm_files()`, `mm_workspaces()` and
  `mm_diff()`, which go through the same bundled helper as collaborators (`mm_py_run()`/
  `mm_py_json()`, :2303-2333). Those are reads that leave nothing on disk or on the server,
  judged by the helper's exit status and its JSON. For them "judged by what it left on disk or
  on the server" is false. Reading "Each call" as "each call to the CLI" from the sentence
  before it is possible (round 3 read it that way), but this README reader cannot tell which
  operations are CLI calls, so even under that reading the population they picture includes
  the reads. Fix: scope it as DESCRIPTION does ("Each `mergin` command is judged by …"), and
  either drop the singling out of collaborators or say what the helper is used for ("History,
  changesets, file lists and collaborators are read through a bundled Python helper"). If the
  helper sentence changes, DESCRIPTION's copy (and the Rd) should change with it to keep the
  two in step, though DESCRIPTION's command sentence holds as written.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

index, diff and changed files read from file
