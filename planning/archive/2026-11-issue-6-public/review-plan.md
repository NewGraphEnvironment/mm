# Plan review for #6 (Plan agent, 2026-11-28, read-only)

Spawned 22:30 UTC, delivered after the baseline. Written here by the session, because a Plan agent
cannot write files; paths into the conventions repo and local paths are left out.

## Blocker

None. Clean or empty: Actions secrets, variables and Dependabot secrets (0 each); deploy keys,
webhooks, rulesets, forks (none); `main` unprotected; one collaborator; 0 workflow artifacts and
0 release assets; default workflow token `read`; Pages public from `gh-pages`; workflows on
`pull_request`, not `pull_request_target`; no wiki content; no git notes.

## Gap

1. Actions run logs become public. Verdict: **folded**. The session read all 20 runs (19 logs,
   172,619 lines): no private reference.
2. `--public-clean` also commits `.claude/settings.json`. Verdict: **folded** into Phase 1's box.
3. Text written after the scans (PR body, commit messages, archived plan) is not re-scanned, and
   the plan described the leak in detail. Verdict: **folded**: the leak description is cut to one
   line, and Phase 3 reads the PR body and archive before the push.
4. No credential scan. Verdict: **folded** as recorded evidence (the reviewer's grep over all 18
   commits found only test placeholders and env-var reads); secret-scanning alerts are read
   after the flip.
5. The wiki is enabled and empty. Verdict: **folded**: switched off in the flip's sitting.

## Ordering

1. Confirm the revision deletion before the PR, since the fallback (refile) changes the number.
   Verdict: **superseded**: the deletion is owed before the flip, after the merge, and the owner
   may instead say the revision stays, so no refile and no number change is in play.
2. A closing keyword closes #6 at the merge, before the flip. Verdict: **folded**: the PR says
   `Relates to #6`; #6 is marked done by hand after the checks.
3. "The marker and the flip land together" is inaccurate. Verdict: **folded** into the plan and
   #6's Decisions.

## Assumption

1. The revision can be deleted in the web UI; proof is `deletedAt` set and `diff` null on that
   node, not `totalCount`. Verdict: **folded**.
2. Issue event payloads show the current body, not the original. Verified by the reviewer.
3. The remote refs (`main`, `gh-pages`, tag v0.1.0, `refs/pull/3/head`, `refs/pull/5/head`) were
   all scanned; both PR heads are ancestors of `main`. Verdict: recorded. (Code-check round 2
   later found residue in the history of these refs that this review's term list did not
   cover; see task_plan.md.)
4. The conventions repo's name in commit messages is also in public repos' history. Verified.
5. `--public-clean` neither refuses nor pushes on a feature branch, and ends by printing push and
   flip commands that must not be acted on. Verdict: **folded** into Phase 1's box.

## Acceptance

Two curls prove visibility, not installability. Verdict: **folded**: raw DESCRIPTION, codeload
tarballs of `main` and the tag, a token-less `pak` install into a temporary library, a retry on
a cached 404, and the above-marker scan re-run after the flip.
