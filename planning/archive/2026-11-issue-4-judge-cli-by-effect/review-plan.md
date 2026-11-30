# Plan review for #4 (Plan agent, 2026-11-29, returned during Phase 4)

Each finding probed against the code or mergin-client 0.14.2 source before a verdict.

| # | finding | verdict |
|---|---|---|
| B1 | helper ignores `MERGIN_URL`; the CLI honours it, so on a self-hosted server a helper-read verdict checks another server | **Confirmed** (`client.py:150` defaults to app.merginmaps.com; `build_client()` passes no url). Folded: new Phase 4b passes `url=os.environ.get("MERGIN_URL")`, with a driver test. Push and sync verdicts had the same gap. |
| G1 | log check: `^Error: ` cannot match a timestamped log line; `pull aborted` missing | Partly already fixed: Phase 2 added `pull aborted` to `.mm_failure_re` (safe for push_verify and sync: neither logs a pull). Folded: add `pull cancelled`; a moved local version must have `pull finished -- at version <post_local>` in this call's log. |
| G2 | no success line required, so an up-to-date copy passes a failed call (bad `MERGIN_AUTH` prints `Detail: Auth token error`, exit 0) | **Confirmed** (`cli.py` 110-114). Folded: require `Done` or `Project is up to date`; fake mode `token`. |
| G3 | remove passes for a project that never existed, and for `a/b/c` | **Confirmed** (`cli.py` 626-633). Folded: name must match `^[^/]+/[^/]+$` (remove, share, collaborators); remove needs `Remote project removed` and no failure line as well as the listing. |
| G4 | python test has no client seam | Declined: the test replaces `mh.build_client`, which is the seam; it runs (not skipped) and passes. |
| G5 | where "highest role" is computed | Folded: R only (`mm_access_to_tibble()`); python test checks pass-through. |
| G6 | a failed share check gives the helper's error, not "share unverified" | Folded into Phase 5 (it was planned for remove only). |
| G7 | `mm_pull()` returns `mm_run()`'s attributes | **Confirmed**. Folded: return `as.character(result)`, as `mm_status()` already does. |
| G8 | pre-check reads the whole history; refuse a server behind local | Since was already set from the local version. Folded: refuse before pulling when the server is behind the local metadata. |
| G9 | unfinished message says "sync again" | Already handled: `mm_pull()` has its own text saying "pull again". |
| G10 | heading prefix matches `### Local changes summary ###` | Not a defect: the pattern is `^### Local changes:` (with the colon), which the summary line does not match. |
| O1 | live probes after the code they could invalidate | Folded: the scratch-project probe of `remove` + listing runs before Phase 6. |
| O2 | `mm_parse_share` tests and Rd change in the same commit | Done in the Phase 4 commit. |
| A1 | four more functions need the helper's Python | Folded into NEWS and roxygen (Phase 8). |
| A2 | exact username match | Folded: compare case-insensitively; document that `user` is a username. |
| A3 | research doc says `Unhandled exception!` exits 1 | **Confirmed wrong** (`cli.py` imports `sys` and `traceback`; the function is valid). Folded into Phase 8. |
| A4 | "every CLI call goes through mm_run" overstates: `mm_download()` calls `system2()` | Folded: reworded; `mm_download()` stays in the CLAUDE.md bullet. |
| A5 | probe name reused same day collides with a scheduled delete | Folded: name carries a time suffix. |
| A6 | eight CLI call sites after Phase 4, not nine | Folded into Phase 8 docs. |
| Acc | fake modes: token, Missing authorization data, remove absent/format/unhandled | Folded into Phases 2, 6. Fake log level name (`INFO`) declined: no pattern reads it. |
| Acc | live real pull, vignette, CLAUDE.md fake bullet | Folded into Phases 7, 8. |
| Scope | warn on pull's conflicted copies; v2 collaborators API | Declined: outside #4. |
