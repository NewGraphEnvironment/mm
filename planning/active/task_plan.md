# Task: Make the repo public to match its pkgdown site (#6)

The pkgdown site at https://www.newgraphenvironment.com/mm/ is public (200, no password field,
checked 2026-11-27), but this repo is still private. The release note to Mergin Maps links both.

Branch `6-make-the-repo-public-to-match-its-pkgdow` off origin/main (7dc41ca). The repo was
written as `pre-public` from its first commit, so it is mostly public-safe already. This work
proves that with scans, fixes what they found, and leaves the flip itself for after the merge.

## What exploration found (2026-11-28)

- **Procedure** (the org's publication-flip procedure): a pre-public repo is not a comms peer
  and has no `comms/`, so its flip is the GitHub setting plus `/claude-md-init --public-clean`.
  Before the flip, every issue, PR, comment and revision is read against the public-repo rule.
- **Tree, every commit's blobs, commit messages**: the private-reference scan (root..HEAD)
  finds 0 added and 0 standing. A grep of all 18 commits, outside CLAUDE.md, for the org's 79
  private repo names, host names, paths and personal names finds only the conventions repo's name: in the
  CLAUDE.md-sync commit trailers (standard, immutable, accepted) and in `dev/dev.R:2` (fixed
  below).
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
  - **#6 leaked**: it named a private repo and a draft's path in it, a person at Mergin Maps
    (in that filename), the owner by name, and the conventions repo. It had no edits and no
    comments.
- The v0.1.0 release notes and the remote branches (`main`, `gh-pages`) are clean.

## Decided at the gate

- #6 is **edited in place, then the owner deletes the one earlier revision** in the web UI
  (owner, 2026-11-28). The number, branch and closing reference stay.
- The **flip happens after the PR merges**, on the owner's go (owner, 2026-11-28). The marker and
  the flip land together.
- Mechanism (decided in the plan): `dev/dev.R:2` is reworded to describe the scaffold checklist
  in words, without pointing at a private repo. The commit-message trailers that name the
  conventions repo stay: commit messages are history, and every public NGE repo carries the
  same trailer.

## Phase 1: Repo text public-safe

- [x] `/claude-md-init --public-clean` on this branch (its settings step read a template the
      published conventions tree lacks; filed upstream in the conventions repo, worked around by reading
      the template from the same pinned commit): `.claude/visibility` becomes `public`, the
      text below the marker is rebuilt from public-safe conventions, and the scan runs before
      the commit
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
- [ ] Ask the owner to delete #6's earlier revision (2026-11-28T20:55:37Z) in the web UI.
      Confirm with GraphQL `userContentEdits` that no revision still carries the leaked text
      (an owed item if it has not happened by the PR)

## Phase 3: Validation and PR

- [ ] `/code-check branch`
- [ ] `/planning-archive`, then `/gh-pr-push` (`Fixes #6`; no `Bump:` since nothing user-facing
      changes)

## Owed at the end (reported, done after merge)

- [ ] #6's earlier revision deleted (owner, web UI) and checked through GraphQL, before the flip
- [ ] On the owner's go after the merge: `gh repo edit NewGraphEnvironment/mm --visibility public
      --accept-visibility-change-consequences`
- [ ] Logged-out checks: `curl` without a token returns 200 for `https://github.com/NewGraphEnvironment/mm`
      and `https://api.github.com/repos/NewGraphEnvironment/mm`; the site still returns 200
- [ ] Tell the owner the Mergin Maps note can go out (in chat only)

## Validation

- [ ] Tests pass (no R code changes; CI's R-CMD-check and pkgdown are green on the PR)
- [ ] `/code-check` clean (once over the branch with `/code-check branch`)
- [ ] PWF checkboxes match landed work
- [ ] `/planning-archive` on completion

How each change is proved: the Phase 1 scans re-run on the branch tip; #6's body and revisions
are re-read through GraphQL; the flip is proved by unauthenticated HTTP status codes, not by
`gh repo view`'s reading.
