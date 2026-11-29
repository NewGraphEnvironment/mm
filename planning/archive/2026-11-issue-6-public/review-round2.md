# Code-check round 2: branch 6-make-the-repo-public-to-match-its-pkgdow vs origin/main (7dc41ca)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (`|` table rows and `<!-- evidence -->` blocks skipped). No heading under `## Rules that stand alone`, Security or Spreadsheets and PDFs read in full (the diff holds no code, secret, config loader or spreadsheet).
- code-check-r.md: no section read in full. The two headings matching what the diff touches ("`R CMD build` ships every top-level directory not in `.Rbuildignore`", "`R CMD build` ships the `.git` FILE when you build from a worktree") were checked against `.Rbuildignore` directly: `^\.git$`, `^\.claude$`, `^CLAUDE\.md$`, `^planning$`, `^research$`, `^dev$` are listed. About 150 headings not read.
- code-check-shell.md: no sections read (no shell in the diff); about 140 headings not read.
- code-check-spatial.md: no sections read (no spatial code in the diff); about 120 headings not read.
- Index, diff and changed files read from file.

## Findings

- **[severity: security]** `planning/active/findings.md:24` (and the same sentence in issue #6's current body, `## Decisions`); `planning/active/task_plan.md:7` and `:15-19` — the record says "every file in the history" is public-safe and that the repo was written public-safe from its first commit. Git history says otherwise. Commit 95591c2 (on `main` through PR #3, and reachable from `refs/pull/3/head`, `refs/pull/5/head` and tag `v0.1.0`) added test fixtures, roxygen/Rd text and comments that commits f4e23f7 and 3bfe393 later removed. Their own messages call what they removed "real-world residue", "renamed guest accounts" and comments describing "one real project" and "one machine". The removed lines are of these kinds: Mergin user handles of two guest accounts with their numeric workspace ids; three Mergin project names, one carrying a client agency's abbreviation; field-form layer names and a field-data path from a project; per-project size measurements; and a test comment naming the tools installed on one machine. None of it is in the tip tree (a `git grep` of HEAD finds none of these tokens), but every commit becomes world-readable at the flip, so the history publishes a client and third parties' account handles, which this repo's `CLAUDE.md` says it never names. The scan recorded at `task_plan.md:15-19` searched only for private repo names, host names, paths and personal names, so it could not see a Mergin handle, a project name or a workspace id. Its "finds only the conventions repo's name" is true of that term list. The conclusion the issue body and `findings.md:24` draw from it, that every file in the history is public-safe, is not. A known-positive was on hand: the two commit messages above name the residue they removed. Rewriting `main` would not clear it, since GitHub keeps `refs/pull/3/head` and `refs/pull/5/head` and users cannot delete them. That makes this the owner's decision before the flip, about stored data: accept the residue as published, publish from a fresh repository with squashed history, or rewrite and ask GitHub Support to purge the PR refs. Whichever is chosen, the false sentence in `findings.md:24`, `task_plan.md:7` and #6's body needs correcting.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "A guard that fails toward pass"

## Other claims checked (no finding)

- The issue #6 body copied at `findings.md:3-30` matches the live body. #6 has two `userContentEdits`, 2026-11-28T20:55:37Z (the first body, still to be deleted, as `task_plan.md` Phase 2 records) and 22:29:39Z, and no comments.
- Issues and PRs #1 to #5, with their revisions, comments and reviews: no hit for the residue tokens above, host names or local paths.
- "All 8 historical versions" of CLAUDE.md: 8 commits on `origin/main` touch it. "All 18 commits": `origin/main` holds 18, as the exploration (dated, root..7dc41ca) said.
- Pages source is `gh-pages` at `/`. `CLAUDE.html` and `CLAUDE.md` return 404 on the site. `flows`, `new_graphiti`, `drift`, `floodplains`, `fly` and `stac_airphoto_bc` are public. The v0.1.0 release notes carry no residue token.
- Round-1 fixes: `task_plan.md` and `dev/dev.R` no longer name the conventions repo (no bare name of the conventions repo in `planning/`, `dev/` or `.claude/`). The history-scan sentence now says it excluded CLAUDE.md, and the comparison names the public `drift` repo. drift's synced CLAUDE.md is one sync behind mm's (it still carries two names mm's latest sync removed), so "the same text" is accurate to within that sync.
- Above-marker CLAUDE.md: only the accepted self-reference.
