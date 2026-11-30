# Code-check round 2: branch `4-judge-every-mergin-cli-call-by-its-effec` vs origin/main

## Checklist read

- code-check-python.md: in full.
- code-check-r.md: by heading. Read "Under `R CMD check`, tests run from a temp dir against the INSTALLED package"; "A `pkg::` call in a test passes `devtools::test()` and fails `R CMD check` if `pkg` is undeclared" (this also covers `%||%` below R 4.4); "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never fires"; "`$` on a list partial-matches, so a longer sibling key answers for a missing one"; "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one"; "A `function(...)` mock hides arguments the real callee no longer accepts"; "Tests that silently do not run". 7 read; the rest (about 160) were not.
- code-check-shell.md: by heading. None read in full. The only shell surface is `system2()` argument quoting, which code-check.md "A wrapper's exit is not the work" covers.
- code-check-spatial.md: by heading. None read: the diff touches no spatial tool.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows skipped. No standalone rule applied.

Index, diff and changed files read from file.

## Clean

No issues found.

What was checked, with the round-1 fix as the focus:

- **`server-version --path` asks by the same key the client's pull uses.** In mergin-client 0.14.2, `pull_project_async()` (client_pull.py:503-522) calls `mp.project_id()` unconditionally. It then asks `get_project_delta(project_id)` when `v2_pull_enabled` is set, and otherwise `project_info(project_path)` by name. `project_info()` (client.py:712-733) sends a UUID-shaped key to `/v1/project/by_uuid/`. So the helper's id lookup matches the v2 pull. On a server without v2 pull, a project renamed on the server is found by id while the pull 404s by name. That 404 prints `Error: ...`, which fails the `done` and failure-line checks, so the result is still an error.
- **The fallback by name for old metadata is never used on a pull that could succeed.** `project_id()` raises `ClientError` only for old metadata (a name with a slash) that has no `project_id`. On that metadata the client's own pull raises the same `ClientError` at line 504, before it asks the server. The CLI prints `Error: ...` and mm_pull() errors. New-style metadata with no `id` raises `KeyError`. It crashes the helper and the client's pull alike, so mm_pull() errors either way.
- **The helper's `MerginProject(path)` has no side effect on a pull.** Its constructor (merginproject.py:48-90) only creates `.mergin/`, `.cache/` and an empty client log handle, and reading the metadata writes nothing. It runs before `n_log_pre` is measured, so the log slice is unaffected. Nothing is printed to stdout, and stderr is kept apart (`merge = FALSE` in `mm_py_run`), so the JSON parse is safe.
- **Comparing against the pre-pull version still separates the outcomes.** A server behind the local copy, a project replaced on the server (a new id: 404, so "could not be read") and a server that cannot be reached all stop before the CLI runs. A phone pushing between the read and the pull leaves `post_num > server_num`, which passes, and the log must still name `post_local`.
- **Adding `pull aborted` to `.mm_failure_re` reaches push and sync too.** Push logs no pull lines. Sync's pulls sit outside the retry `try` in `sync_project_generator()` (client.py:1665), and mm_sync() reads failure lines from CLI output only. So a `pull aborted` line always comes with a raise.
- **mm_remove()'s listing is paginated** (`cmd_projects_list`, per_page 100, until an empty page) and compared by full name. **mm_share()'s readback** reads `project_user_permissions()`, the lists `add_user_permissions_to_project()` writes. **mm_access_to_tibble()** uses `[[` with exact names and handles an absent `editors`. `%||%` is defined in the package (R/mm.R:2048), as `Depends: R (>= 4.1)` needs. Every package the tests reach with `::` is declared in DESCRIPTION.
- **Executed:** the six changed test files were run in a detached worktree at c0ca2f3 with `NOT_CRAN=true`: pull 25, pyclient 4, collaborators 15, share 12, remove 9, status 9 passing, with 0 failed, 0 errors and 0 skipped. So the real-Python `_server_version` test ran against the installed client's `MerginProject` and did not skip. The worktree was then removed and the checkout is unchanged.

Observation, not a finding: the helper prefers `MERGIN_USERNAME`/`MERGIN_PASSWORD` over `MERGIN_AUTH`. The CLI's `get_client()` prefers an unexpired `MERGIN_AUTH`. If both are set and name different users, the CLI acts as one login and the helper checks as the other. Every check this branch adds would then fail toward an error (unverifiable, or a refused pull), not toward a false pass, so nothing is broken.
