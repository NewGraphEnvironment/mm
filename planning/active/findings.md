# Findings — Make the repo public to match its pkgdown site (#6)

## Issue context

The body as rewritten 2026-11-28 (the first body leaked private references; see task_plan.md):

**If we do it:** mm can be installed and read by anyone, and the release note to Mergin Maps can go out with links that work. **If we never do:** the pkgdown site is public while the repo it points to returns 404.

## Problem

The pkgdown site at https://www.newgraphenvironment.com/mm/ is public (200, no password field, checked 2026-11-27), but this repo is still private. The release note to Mergin Maps links both.

## Proposed solution

The publication flip for a repo written as public from its first commit:

1. `/claude-md-init --public-clean`, so `CLAUDE.md` and `.claude/visibility` read public.
2. Read every issue and PR body, and their earlier revisions, for private references. Rewrite any that leaked, and delete the earlier revisions in the web UI.
3. Confirm there is no `comms/` directory.
4. Switch the repo to public, then confirm the GitHub link resolves logged out.

## Decisions

- Checked 2026-11-28: the current tree, the commit messages, the CLAUDE.md versions, the Actions logs and the other issue and PR bodies and revisions are public-safe. This issue's first body was not. It is rewritten here, and its earlier revision is deleted before the flip.
- The git history is not. The first commit's tests, docs and comments carried real-world account handles, workspace ids, project names and layer names, which two later commits replaced with neutral fixtures. The tip is clean; the older commits stay reachable from `main`, the release tag and the PR refs. How the history is published is the owner's decision, pending.
- The visibility switches after the PR that sets the marker to `public` merges.

## Plan

1. On the branch: `--public-clean`, CLAUDE.md's opening reworded to public, one comment in `dev/dev.R` reworded, and the scans re-run.
2. This body rewritten; its earlier revision deleted.
3. PR, merge, then the flip and the logged-out checks.

## Errors Encountered

| Error | Resolution |
|-------|------------|
| `--public-clean` step 3b: `FileNotFoundError` on `<published tree>/templates/claude-settings-public.json` (the published tree extracts only `conventions/` and `skills/_shared/`) | Filed in the conventions repo; read the template from the same pinned commit with `git show <sha>:templates/...` and passed that path. Same content: `{"attribution": {"sessionUrl": false}}` |
