## Outcome

The last five `mergin` CLI wrappers that trusted a zero exit are now judged by their effect.
`mm_pull()` reads the server's version first (by project id, as the client's own v2 pull asks)
and then needs the CLI's success line, a finished-pull log line for a moved version, the local
version at or above the server's, and no unfinished pull state, which the CLI reports as
`Done`. `mm_status()` needs the report's headings. `mm_remove()` needs `Remote project removed`
and the project gone from `mm_list()`. `mm_share()` reads the grant back and gains `editor`.
`mm_collaborators()` reads the access lists through a new helper subcommand instead of
parsing `mergin share`. Learned on the way, from the client source and a plan review:
`share` and `share-add` catch no `ClientError`, so they exit 1 and only a failed login exits 0
(the issue had this the other way round); the helper ignored `MERGIN_URL`, so on a self-hosted
server its checks read a different server from the one the CLI acted on (now fixed for every
helper call); `mergin share` duplicated owners and writers as readers on servers without the
editor role; and the research file wrongly said the unhandled-exception path exits 1. What
the client does is kept in
[`research/mergin_client_behaviour.md`](../../../research/mergin_client_behaviour.md).

## Measurement

Live, against the public server on two scratch projects created and removed for the purpose
(2026-11-29): a project scheduled for deletion drops out of `projects-list` at once, which is
what makes the listing a verdict for `mm_remove()`; removing a missing project prints
`HTTP Error: 404` and exits 0; a real pull prints an empty progress line then `Done` and logs
`pull finished -- at version v2`; a workspace project's v1 access lists are empty (the creator
included), so `mm_collaborators()` lists project-level grants only, and a `share-add` grant
does appear in them. The test suite went from 450 to 522 passing; every new check went red
when removed, 17 checks plus the id lookup (table in `findings.md`). `/code-check branch` ran
three rounds: round 1 found that the pre-pull read went by name while a v2 pull goes by id,
and the next two were clean.

Closed by: the pull request for branch 4-judge-every-mergin-cli-call-by-its-effec
