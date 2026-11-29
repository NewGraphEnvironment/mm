# Task: Make the repo public to match its pkgdown site (#6)

The pkgdown site at https://www.newgraphenvironment.com/mm/ is public (200, no password field,
checked 2026-11-27), but this repo is still private. The release note to Mergin Maps links both.

Branch `6-make-the-repo-public-to-match-its-pkgdow` off origin/main (7dc41ca). The repo was
written as `pre-public` from its first commit, and its current tree is public-safe; its history
is not (below). This work proves the tree with scans, fixes what they found, and leaves the flip
itself for after the merge.

## What exploration found (2026-11-28)

- **Procedure** (the org's publication-flip procedure): a pre-public repo is not a comms peer
  and has no `comms/`, so its flip is the GitHub setting plus `/claude-md-init --public-clean`.
  Before the flip, every issue, PR, comment and revision is read against the public-repo rule.
- **History residue (found by code-check round 2, `review-round2.md`).** Commit 95591c2 (the
  second, which added the Mergin client code) put real-world Mergin account handles with
  workspace ids, project names (one with a client agency's abbreviation), field-form layer names
  and a comment on one machine's tools into tests, roxygen and comments. Two later commits replaced them; the tip is clean, and so is
  every `gh-pages` commit (checked per term). The older commits are reachable from `main`, tag
  v0.1.0 and `refs/pull/3/head` and `refs/pull/5/head`, which GitHub does not let a user
  delete. The scan below searched for repo names, hosts, paths and personal names, so it could
  not see a handle, a project name or an id. **Decided by the owner, 2026-11-28: published as
  it is** (below).
- **Tree, every commit's blobs, commit messages**: the private-reference scan (root..HEAD)
  finds 0 added and 0 standing. A grep of all 18 commits, outside CLAUDE.md, for the org's 79
  private repo names, host names, paths and personal names finds only the conventions repo's name: in one
  commit message, 7dc41ca's (the CLAUDE.md sync), and in `dev/dev.R:2` (fixed below).
- **CLAUDE.md**: all 8 historical versions scan CLEAN below the marker. The generated text
  there names a few private repos by bare name, never by URL or `name#N`; the public `drift`
  repo's synced CLAUDE.md carries the same text. The above-marker scan
  reports only `NewGraphEnvironment/mm`, which is flagged because mm is still private and clears
  at the flip. Lines 13-15 say "pre-public … private on GitHub for now", which needs rewording.
- **No `comms/`** directory. Pages serves from `gh-pages` (the built site, not the repo).
  `CLAUDE.html` returns 404 on the site. The `flows` reusable workflows and `new_graphiti` (the
  hex logo URL) are public, so CI keeps working after the flip.
- **Issues and PRs** (#1–#6) were read with GraphQL, including revisions and renames:
  - #1, #2, #4 and their revisions, and #4's rename (old title is fine): clean.
  - #3, #5: the R&D tracking cross-reference, the public-repo rule's one allowed private
    pointer. Keep it.
  - **#6's first body carried private references.** It had no edits and no comments.
- The v0.1.0 release notes and the tips of `main` and `gh-pages` are clean.
- **Found by the Plan review (`review-plan.md`), checked read-only:** no Actions secrets or
  variables, no deploy keys, webhooks, rulesets or forks, no workflow artifacts or release
  assets; workflows use `pull_request`, not `pull_request_target`; no git notes; the wiki is
  enabled and empty; all 6 `gh-pages` commits and the tip trees of the `refs/pull/*/head` refs (both
  ancestors of `main`, so their history carries the residue above) are clean. A credential-shaped grep of all 18 commits finds only test placeholders
  and env-var reads. Issue event payloads carry the current body, not the original.
- **Actions run logs become public too.** All 20 runs were read (19 logs, 172,619 lines; one
  cancelled run has no log): no private reference.

## Decided at the gate

- #6 is **edited in place, then the owner deletes its first revision** (2026-11-28T20:55:37Z,
  the only one of its earlier revisions with private references) in the web UI (owner,
  2026-11-28). The number and the branch stay.
- The **flip happens after the PR merges**, on the owner's go (owner, 2026-11-28). Between the
  merge and the flip `main`'s marker reads `public` while GitHub reads private, which is
  harmless: every writer treats `pre-public` and `public` alike.
- **The history is published as it is**, residue included (owner, 2026-11-28, offered a fresh
  repo or a rewrite: "i dont care about any of that. lets releasee as is"). That answer was
  about the git history; #6's first revision holds another kind of reference, so it is asked
  separately (Owed).
- Mechanism (decided after the Plan review): the PR body says `Relates to #6`, not a closing
  keyword, because merging is not the flip; #6 is marked done by hand once the logged-out
  checks pass. The empty wiki is switched off in the same sitting as the flip, since a public
  repo's wiki is editable by any GitHub user unless restricted.
- Mechanism (decided in the plan): `dev/dev.R:2` is reworded to describe the scaffold checklist
  in words, without pointing at a private repo. The one commit message that names the
  conventions repo (7dc41ca) stays: commit messages are history.

## Phase 1: Repo text public-safe

- [x] `/claude-md-init --public-clean` on this branch (its settings step read a template the
      published conventions tree lacks; filed upstream in the conventions repo, worked around by reading
      the template from the same pinned commit): `.claude/visibility` becomes `public`, the
      text below the marker is rebuilt from public-safe conventions, and the scan runs before
      the commit. It also commits `.claude/settings.json` (`attribution.sessionUrl: false`), and
      ends by printing push and flip commands, which are not acted on: the push goes through
      `/gh-pr-push` and the flip waits for the owner
- [x] Reword CLAUDE.md's opening (lines 13-15) from "pre-public … private for now" to public,
      keeping the rule that code, tests, commits, issues and PRs name no client, project, host or
      private repository
- [x] Reword `dev/dev.R:2` to name the scaffold checklist in words, without the private repo
- [x] Confirm there is no `comms/`; the rendered-file scan of CLAUDE.md CLEAN; the above-marker
      scan shows only the self-reference to mm; the private-reference scan 0 added, 0 standing

## Phase 2: Issue and PR text

- [x] Rewrite #6's body in public terms: the problem, the flip steps, and "the release note to
      Mergin Maps" with no repo, path or person named. The private follow-up (sending the note)
      goes only in the report to the owner, never into mm text
- [x] Correct #6's Decisions: the marker lands at the merge and the flip after it
- [x] Ask the owner to delete #6's first revision (2026-11-28T20:55:37Z) in the web UI: asked in
      the session's reports; not yet done, so it is owed before the flip

## Phase 3: Validation and PR

- [x] `/code-check branch`
- [x] Read the PR body and the archived planning files against the public-repo rule before
      pushing (the scans ran before they were written)
- [x] `/planning-archive`, then `/gh-pr-push` (`Relates to #6`; no `Bump:` since nothing
      user-facing changes)

## Owed at the end (reported, done after merge)

- [x] Before the flip: #6's first revision deleted by the owner in the web UI, or the owner's word
      that it may stay. Proof of a deletion: that GraphQL `userContentEdits` node has `deletedAt`
      set and `diff` null (done 2026-11-29: the owner deleted #6 itself; #8 replaces it)
- [ ] On the owner's go after the merge: `gh repo edit NewGraphEnvironment/mm --visibility public
      --accept-visibility-change-consequences`, and `--enable-wiki=false`
- [ ] Logged-out checks, retried once against a cached 404: `curl` without a token returns 200
      for the repo page, `api.github.com/repos/...`, `raw.githubusercontent.com/.../main/DESCRIPTION`,
      and `codeload.github.com` tarballs of `main` and `refs/tags/v0.1.0`; the site still 200
- [ ] A stranger's install: `pak::pak("NewGraphEnvironment/mm")` into a temporary library where
      `gh::gh_token()` returns `""` (HOME and git config pointed away from the credential helper)
- [ ] Re-run the above-marker CLAUDE.md scan: the self-reference hit clears
- [ ] Read the secret-scanning alerts GitHub turns on for a public repo
- [ ] Mark #8 done by hand once the checks pass
- [ ] Tell the owner the Mergin Maps note can go out (in chat only)

## Validation

- [ ] Tests pass (no R code changes; CI's R-CMD-check and pkgdown are green on the PR)
- [x] `/code-check` clean (once over the branch with `/code-check branch`)
- [x] PWF checkboxes match landed work
- [x] `/planning-archive` on completion

How each change is proved: the Phase 1 scans re-run on the branch tip; #6's body and revisions
are re-read through GraphQL; the flip is proved by unauthenticated HTTP status codes, not by
`gh repo view`'s reading.
