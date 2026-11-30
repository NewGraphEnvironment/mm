# Code-check round 3: branch `4-judge-every-mergin-cli-call-by-its-effec` vs origin/main

## Checklist read

- code-check-python.md: in full.
- code-check-r.md: by heading. Read 7 sections: "Cross-function consistency for label/string normalization"; "`$` on a list partial-matches, so a longer sibling key answers for a missing one"; "Under `R CMD check`, tests run from a temp dir against the INSTALLED package"; "`match()` treats NA as a matchable VALUE, so two unknowns join to each other"; "A `pkg::` call in a test passes `devtools::test()` and fails `R CMD check` if `pkg` is undeclared"; "`system2(stdout = TRUE)` warns on a non-zero exit instead of raising, so a `tryCatch(error =)` around it never fires"; "`tryCatch()` nests its handlers, so a `stop()` in one is caught by a later one". The rest (about 160) were not read.
- code-check-shell.md: by heading, none read. The diff's only shell surface is `system2()` quoting, which "A wrapper's exit is not the work" in code-check.md covers.
- code-check-spatial.md: by heading, none read. The diff touches no spatial tool.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows and evidence blocks skipped. No standalone rule applied.

Index, diff and changed files read from file.

## The mechanism behind round 1's finding

**The action and its verdict each work out on their own which target they address, from the same input, and the two routes agree only in the common case.** The CLI decides which server, login, project key, directory and log file it acts on. The verdict works out its own answer from the user's arguments or from `.mergin/mergin.json`. Nothing ties the two together. So a check that agrees with the CLI on the happy path can ask about a different object once one input moves. In round 1 the project was renamed on the server. The CLI's v2 pull addressed it by `id` and the check addressed it by the stored `name`.

The two lists that happened to agree were the client's own list of keys (id for a v2 delta, name for v1 `project_info`, name for delete, share and status) and mm's assumption that "the project" is a single key. They matched for every project that had never been renamed.

The question for each place below: does the verdict ask by the same key, through the same path, as the action it judges? If not, which way does a mismatch fail?

## Every place the mechanism reaches in this diff

Read against mergin-client 0.14.2 (`cli.py`, `client.py`, `client_pull.py`, `merginproject.py`) and R/mm.R at c0ca2f3.

| # | Verdict | CLI's key / path | Verdict's key / path | Holds? |
|---|---|---|---|---|
| 1 | `mm_pull()` pre-check: the server's version | `pull_project_async()` reads `mp.project_id()` unconditionally (client_pull.py:504). It asks `get_project_delta(id)` when `v2_pull_enabled`, else `project_info(name)` | helper `_server_version()`: `MerginProject(path).project_id()`, then `project_info(id)` (by_uuid route), and by name only on old metadata without an id | **Holds.** Same key on v2. On a v1 server a renamed project 404s by name in the CLI, which is caught by `done` and the failure lines, so a mismatch fails toward an error. With old metadata and no id, the client's pull raises the same `ClientError` at line 504, before any server call. |
| 2 | `mm_pull()` pre-check: which directory | CLI runs with `dir = path` (`withr::with_dir`), so `os.getcwd()` | helper gets `--path path`, resolved against R's working directory | **Holds.** `path` is `fs::path_expand()`ed first (R/mm.R:290), so neither `~` nor a relative path can resolve differently. `MerginProject` does `abspath` from the same working directory that `with_dir` started from. |
| 3 | Which server, for every helper check (pull, remove, share, collaborators) | `cli()` `--url` from `envvar="MERGIN_URL"`, default `MerginClient.default_url()`. click ignores an empty env var | `build_client()`: `os.environ.get("MERGIN_URL") or None`, and `MerginClient(url=None)` falls back to `default_url()` (client.py:150) | **Holds.** Both treat unset and empty the same way and pass the string through the same constructor. |
| 4 | Which login | `get_client()` prefers an unexpired `MERGIN_AUTH`, then username and password | `build_client()` prefers username and password | **Differs, accepted** (round 2). A different login can only make a check unreadable or refused, never a false pass. |
| 5 | `mm_pull()` post-check: the local version | the client writes `mergin.json` `version` in `update_metadata()` (client_pull.py:750) | `mm_local_version(path)`, the same file and field | **Holds.** |
| 6 | `mm_pull()`: the log slice and `pull finished -- at version vN` | the project logger writes to `meta_dir/client-log.txt` (merginproject.py:98), always. `MERGIN_CLIENT_LOG` redirects only the `mergin.client` logger, which carries no pull lines. The line is `job.mp.version()`, read after `update_metadata` | `fs::path(path, ".mergin", "client-log.txt")`, compared to `post_local` | **Holds.** Same file, same field. The helper's `MerginProject()` runs before `n_log_pre` is counted. |
| 7 | `mm_pull()`: the unfinished pull state | `meta_dir/unfinished_pull` (merginproject.py:58), checked by `has_unfinished_pull()` | `fs::path(path, ".mergin", "unfinished_pull")` plus the log line | **Holds.** A state left over from before is resolved at the start of the next pull (client_pull.py:495), before the up-to-date return, so "pull again" works even with nothing new on the server. |
| 8 | `mm_status()` | `project_status()` asks by name | none on the server: the report's own headings | **Holds trivially.** If the name differs, the CLI prints `Error: ...` in place of the headings, so mm_status() errors. |
| 9 | `mm_remove()`: the listing | `remove` splits `ns/p` and calls `delete_project("ns/p")`, a `DELETE /v1/project/ns/p` by name | `mm_list(sub("/.*$", "", name))`, then `paginated_projects_list(namespace=ns)` paged to the end, compared to `namespace/name` exactly | **Holds, with one condition.** Same namespace split, same name key. The `namespace` filter is documented as "like", so it returns a superset, which still contains the project if it is there. The condition: `name %in% listed` is case-sensitive. If the server matched project paths case-insensitively and the user wrote a different case, this leg could not see a project that survived. It would only matter after the CLI printed `Remote project removed`, which happens only when the DELETE for that same key returned 2xx, so the leg is defence in depth. Not raised as a finding. |
| 10 | `mm_share()`: reading the grant back | `share-add` calls `add_user_permissions_to_project(name)`, which uses `project_info(name)` and then a PUT to `/v1/project/name` with `*names` lists | `mm_collaborators(name)`, then `project_user_permissions(name)`, which reads `project_info(name)["access"]["*names"]` | **Holds.** Same project key and the same lists, written and read. The user is compared with `tolower()` on both sides. An email the server accepted would come back as a username and fail toward an error, which the message names. |
| 11 | `mm_collaborators(namespace=)` | none (read only) | `mm_list()`'s `namespace/name`, passed to `project_user_permissions` | **Holds.** The key comes from the server's own listing. The "like" filter's superset is a scope question that predates this branch: mm_list() was already the lister. |
| 12 | `mm_pull()`: the server's version against the local one | the CLI pulls to whatever version the server is at when it runs (`delta.to_version`) | the version read before the call, by the same id | **Holds.** A push in between leaves `post_num > server_num`, which passes, and the log must still name `post_local`. |

Termination: these 12 rows cover each server read and each local read that a verdict in the diff makes. The diff makes four kinds of server read: `server-version`, `projects-list`, `collaborators`, and the `MERGIN_URL` choice behind all three. It makes four kinds of local read: `mergin.json`, the client log, `unfinished_pull`, and the CLI's own output. Each is listed with the key or path the CLI used for the same object. Only row 4 differs in a way that reaches a verdict, and it is an accepted tradeoff that fails toward an error.

## Clean

No issues found.
