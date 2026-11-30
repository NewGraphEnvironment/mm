# Code-check round 1: #4, branch vs origin/main

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (table rows and evidence blocks skipped).
- code-check-r.md: 6 headings read ("`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never fires"; "Under `R CMD check`, tests run from a temp dir against the INSTALLED package"; "A `pkg::` call in a test passes `devtools::test()` and fails `R CMD check` if `pkg` is undeclared"; "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one"; "`$` on a list partial-matches, so a longer sibling key answers for a missing one"; "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"); 128 not read.
- code-check-shell.md: 0 read, 75 not (the diff has no shell code; `system2()` quoting is covered by the R heading and the Mechanisms prose).
- code-check-spatial.md: 0 read, 99 not (no spatial code in the diff).
- Index, diff and changed files read from file.

## What was checked against the client source (mergin-client 0.14.2)

These were checked and hold. They are listed so the next round does not check them again:

- `cli.py` `pull` prints `Done` / `Project is up to date`; `status` prints the three headings only after `project_status()` returns, and on an unfinished pull it prints a yellow warning above them that no `.mm_failure_re` pattern matches, so `mm_status()` still passes; `remove` prints `Remote project removed`; `share-add` catches nothing.
- `client_pull.py` logs `--- pull finished -- at version vN` after `update_metadata()`, `--- failed to complete pull -- project left in the unfinished pull state` in its place, and `--- pull aborted` / `--- pull cancelled` on failure. Every `mp.log.error` in the pull path comes before a raise, so a pull that succeeds writes no line matching the failure regex. `resolve_unfinished_pull()` ends with `shutil.rmtree(unfinished_pull_dir)`, so the "pull again" remedy is accurate and the second `mm_pull()` passes (its version was already moved by the first).
- `.mergin/client-log.txt` is a plain `FileHandler` with no rotation, so slicing by line count is sound.
- `project_versions(since=)` filters `num_since <= v <= num_to` after paging, so a server behind the local copy on the same page gives an empty list (the `is.na(server$num)` branch). On a page past the end, `versions[-1]` raises `IndexError` and the pull stops at "could not be read". Both stop before the CLI runs.
- `MerginClient(url=None)` falls back to `default_url()`, which is the CLI's `--url` default, and `envvar="MERGIN_URL"` is how the CLI reads it. The helper's `or None` matches.
- `add_user_permissions_to_project()` appends to every lower list (writer adds to editors when present, and to readers), so the highest-first dedup in `mm_access_to_tibble()` is right. `project_user_permissions()` omits `editors` when the server has no `editorsnames`, which `[[` handles.
- `mm_access_to_tibble()` and the fake read with `[[` or keys that have no prefix siblings, so `$` does not partial-match anywhere in the diff.

## Findings

- **[severity: fragile]** R/mm.R:300-315 (`mm_pull()`): the pre-pull server read now addresses the project by the name stored in `.mergin/mergin.json` (`mm_project_name()` then the helper's `versions --project <ns/name>`). The CLI does not always use the name. On a server that advertises `v2_pull_enabled`, `pull_project_async()` asks for the delta by `mp.project_id()` (client_pull.py:516-518). Its finalize step then writes the server's current metadata, the current name included, through `update_metadata()`. So when a project has been renamed on the server, a v2-pull server lets `mergin pull` work and fix the stale local name. `mm_pull()` refuses before that pull ever runs: the read by the old name returns 404, and the user gets "the server's version ... could not be read, so nothing was pulled". The local copy cannot repair itself through `mm_pull()`, because the pull that would update the name is the one being refused. Before this branch, `mm_pull()` worked in this case. On servers without v2 pull the CLI's own `project_info(project_path)` 404s too, so nothing is lost there. I did not measure this live (no rename was probed), and `mm_push()`/`mm_sync()` already verify by name, but only after their CLI call has run. One way out: when the read fails, fall back to the old exit-code-plus-success-line path and say the version check was skipped. Another: read the server state by project id, which the metadata carries.
  - **Rule:** code-check.md "A proxy is not the property"

No other issues found. The accepted tradeoffs listed in the brief were not re-flagged.
