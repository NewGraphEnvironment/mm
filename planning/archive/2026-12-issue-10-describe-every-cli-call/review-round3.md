# Code check, round 3: #10 (DESCRIPTION, README, NEWS, mm-package.Rd)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows and evidence
  blocks skipped), plus "Documentation Staleness" under `## Rules that stand alone`. The other
  headings under `## Rules that stand alone` (12), `## Security` (6) and `## Spreadsheets and
  PDFs` (5) were not read: none names a tool or pattern this prose-only diff uses.
- code-check-r.md: read "`system2(stdout = TRUE)` warns on a non-zero exit instead of
  raising, so a `tryCatch(error =)` around it never fires" (the exit-code claims rest on how
  `mm_run()` and `mm_download()` read the status). All other headings unread.
- code-check-shell.md: no headings read; all unread (the diff runs no shell).
- code-check-spatial.md: no headings read; all unread (no spatial code).

## The mechanism behind round 1

Round 1's finding came from a **summary standing in for each member's own verdict code**.
NEWS 0.2.0 says "Every `mergin` CLI call is now judged by its effect", using "effect" loosely
(anything but the exit code, so it can include `mm_status()`'s headings). The diff restated that
summary in a strict form, "effect on disk or on the server", without running the strict form
against each call's code, and the member whose verdict is printed output alone (status) broke it.
Two things went unstated: what "effect" means, and **which population "each call" covers**. So
the places it reaches are every universal sentence about how calls are judged, checked twice:
does each member's verdict need a disk or server state, and does the sentence fix its own
population?

## Where it reaches, each checked against `R/mm.R` (code unchanged since v0.2.0:
`git diff --stat v0.2.0 HEAD -- R/ inst/ vignettes/` is empty)

Per member, the strict reading (a disk or server state is required for success):

| call | verdict in code | disk or server state required |
|---|---|---|
| create (L80, L104) | `Created project <name>` line and the `.mergin/` scaffold | yes, the scaffold. The client writes it from `project_info()` after the server creates the project, before it uploads the content, so the upload half rests on the printed line. The text still holds ("judged by its effect" is not "only by") and the old text made the same claim. |
| remove (L173) | `Remote project removed`, no failure line, and absent from `mm_list()` | yes, the listing |
| status (L238) | exit 0, both headings, no failure line above them | no: the named exception |
| pull (L329) | `Done` or up to date, log lines, local version against the server version read before, no unfinished pull | yes |
| download (L511) | `mergin.json` at the pinned version and every listed file on disk | yes |
| push (L751) | the client-log `push finished - new project version vN` line (the CLI's stdout never prints it: mergin-client 0.14.2 logs only to file handlers), else `mm_push_verify()` against the server | yes, accepted in round 2 |
| sync (L867) | success line, no local changes left, server version and author | yes |
| share-add (L2198) | non-zero exit raises; grant read back through the helper | yes |

`mm_healthcheck()` locates the CLI and never runs it. So every CLI member holds under the
strict reading with status named, and "never takes the client's exit code as the verdict" holds:
a non-zero exit is a failure signal at most, never success on its own.

Per shipped text:

- README.md:13-17. Scoped to the CLI by its own sentence ("The `mergin` command-line client
  exits 0 … so mm never takes its exit code as the verdict … Each call"). Holds.
- NEWS.md:3-6. "no `mergin` CLI call": scoped. "each is judged by its effect, or, for a status,
  by the report's headings" uses the loose sense and names the exception. "as has been true since
  0.2.0" holds (empty diff above). #10 resolves to this issue's title. Holds.
- DESCRIPTION:17-21 and man/mm-package.Rd:11 (word for word the same). Population not fixed by
  the text: see the finding.
- vignettes/getting-started.Rmd:89, 109-110, 126-133. Per-call statements (share reads the grant
  back; a status without headings is an error; sync's four checks). Each matches the code.
- man/ per-function pages (mm_push, mm_download, mm_remove, mm_share, mm_status, mm_pull,
  mm_sync, mm_collaborators, mm_py_json). These are the per-call sources; each matches its
  function body above.
- NEWS 0.1.0 and 0.2.0: historical, left as released (not flagged).
- "Collaborators are read through a bundled 'Python' helper": `mm_collaborators()` (L2118)
  calls `mm_py_json(c("collaborators", …))`, which runs `inst/python/scripts/mergin_history.py`
  via `system.file()`; the script is tracked and only `inst/python/.venv` is build-ignored. Holds.

## Findings

- **[severity: fragile]** DESCRIPTION:17-19, man/mm-package.Rd:11 — "Wraps the 'mergin'
  command-line client and its 'Python' library, and never takes the client's exit code as the
  verdict: each call is judged by its effect on disk or on the server, or, for a status, by the
  headings …". This is round 1's mechanism one axis over, the population of "each call" this
  time rather than the meaning of "effect". The nearest antecedent of "each call" is the client
  *and its 'Python' library*, and the package is named `mergin-client` for both. Read that way the
  sentence covers every library call made through the helper: `mm_history()` (L1516),
  `mm_list()` (L2480), `mm_files()` (L2566), `mm_changeset()`, `mm_workspaces()`,
  `mm_workspace_usage()`, `mm_diff()`. These are reads with no effect, judged by the helper's exit
  status (`mm_py_run()`, `error = TRUE`) and its JSON parsing. On those calls "judged by its
  effect on disk or on the server" is false. The README (scoped by its own sentence) and the NEWS
  bullet ("no `mergin` CLI call") fix the population; the DESCRIPTION, which CRAN-style readers see
  on its own, does not. The sentence holds if "each call" means each call to the `mergin` command.
  Fix: say so, e.g. "each 'mergin' command is judged by …", in DESCRIPTION, then regenerate the
  Rd.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies"

index, diff and changed files read from file
