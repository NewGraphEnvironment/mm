# Code-check round 3: branch 6-make-the-repo-public-to-match-its-pkgdow vs origin/main (7dc41ca)

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (`|` table rows and `<!-- evidence -->` blocks skipped). No heading under `## Rules that stand alone`, Security or Spreadsheets and PDFs read in full: the diff holds no code, config loader or spreadsheet. The Security index lines were used for the credential re-check below.
- code-check-r.md: no section read in full. The two headings matching what the diff touches ("`R CMD build` ships every top-level directory not in `.Rbuildignore`", "`R CMD build` ships the `.git` FILE when you build from a worktree") were settled in rounds 1 and 2 against `.Rbuildignore`, and the diff does not change `.Rbuildignore`. About 150 headings not read.
- code-check-shell.md: no sections read (no shell in the diff); about 140 headings not read.
- code-check-spatial.md: no sections read (no spatial code in the diff); about 120 headings not read.
- Index, diff and changed files read from file.

## The mechanism

Each of the three earlier notes and findings has the same shape: a verdict ("clean", "public-safe", "found only", "the owner waived it") was written wider than the check behind it. The check had a scope (a term list of private repo names, hosts, paths and personal names; the tip of a ref rather than its history; an owner's answer to one question), and the sentence reporting it dropped that scope. Round 1's history-scan sentence omitted that it excluded CLAUDE.md. Round 2's "every file in the history is public-safe" came from a term list that could not see a Mergin handle, project name or workspace id. This round finds the same widening in two places it has not yet been fixed. One is a decision rather than a scan, and it bears on the most serious class of leak.

## Findings

- **[severity: security]** `planning/active/task_plan.md:60-62` and the Phase 2 box (`task_plan.md`, "Ask the owner to delete #6's earlier revision ... waives it"). The plan reads the owner's answer to the git-history question ("published as it is", offered a fresh repo or a rewrite) as also waiving deletion of #6's first revision. That revision is still live: GraphQL `userContentEdits` on #6 shows 4 nodes, and the oldest (`editedAt` 2026-11-28T20:55:37Z) has `deletedAt: null`. Its text is a different class from the history residue the owner was asked about. It names a private repository, gives a private file path that contains a person's first name, names a person, and names the conventions repo with one of its files. Every issue revision becomes world-readable at the flip. The history question was about Mergin fixture residue in old commits, so stretching the answer to cover private references in an issue revision widens it to a second instance the owner was not shown. The plan itself labels this an inference ("Read as covering"). The planning text, the issue body and the progress log now give three accounts:
  - `task_plan.md:55-56`: the owner deletes it.
  - `task_plan.md:60-62` and Phase 2: the deletion is waived and no longer a precondition.
  - #6's live body, `## Proposed solution` step 2 and `## Plan` step 2 (copied at `findings.md:18` and `findings.md:31`): the earlier revisions are deleted.
  - `progress.md:8`: the revision "awaits deletion by the owner".

  Fix: before the flip, either get the owner's explicit word on this revision, naming what it holds (by kind), or delete it in the web UI (one action, proved by `deletedAt` set). Then make the plan, #6's body and progress.md tell one account. Until then, #6's body claims a deletion the plan says will not happen.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" ; code-check.md "Written data outlives the fix"

- **[severity: fragile]** `planning/active/task_plan.md:43` and `:47-48`. These lines say "the remote branches (`main`, `gh-pages`) are clean" and that "the `refs/pull/*/head` refs (both ancestors of `main`) are clean". Lines 16-23 of the same file, and `findings.md:25`, say the history reachable from `main`, `refs/pull/3/head` and `refs/pull/5/head` carries the residue. Both statements are true only of the refs' tip trees. The scan behind them was of tips, or used the term list that could not see the residue. Checked: commit 95591c2, which introduced the residue, is an ancestor of `main` (7dc41ca), `refs/pull/3/head` (9852c23), `refs/pull/5/head` (f12e870) and tag v0.1.0 (2e54b05). `gh-pages` is the one ref of the three for which "clean" holds over its whole history. A record that is about to be archived and published calls the same refs both clean and not clean. `review-plan.md` Assumption 3 already carries the correction in a parenthesis; the task_plan restatements of it do not. A third instance of the same widening sits in #6's live body, `## Proposed solution` ("a repo written as public from its first commit", copied at `findings.md:16`). That is the premise round 2 disproved, and the same body's `## Decisions` contradicts it. Fix: scope each sentence to the tip ("their tip trees are clean; their history is not, above"), and say "written to be public" or "marked pre-public" in #6.
  - **Rule:** code-check.md "A proxy is not the property" ; code-check.md "A guard's scope, escape hatches, and remedies"

## Every place the mechanism reaches, with a measured verdict

| claim | where | verdict and evidence |
|---|---|---|
| the current tree is public-safe | task_plan.md:7; findings.md:24; #6 Decisions | Holds. The tip has none of round 2's identifying residue (the handles, workspace ids, project names, form-layer names, machine-tool comment): `git grep` of HEAD for them is empty. What matches at the tip is neutral fixture names and a generic field-data directory layout. A grep of the tree outside CLAUDE.md for the org's 79 private repo names: only `dev/dev.R:2` before this branch, none after. |
| the tip is clean, and so is every `gh-pages` commit (checked per term) | task_plan.md:19-20 | Holds. `gh-pages` deploys came only from 112ce5f (before the residue) and fe56712 onward (after its removal). A residue-token grep over all 6 `gh-pages` commits finds only the same generic directory layout the tip carries. |
| the history is reachable from `main`, tag v0.1.0 and both PR refs | task_plan.md:20-22; findings.md:25 | Holds (95591c2 is an ancestor of each). |
| the residue came from the first commit, and two later commits replaced it | task_plan.md:16-19; findings.md:25 | Holds. Residue tokens appear in 95591c2 (and in e7361e2, which only changed URLs on top of it). f4e23f7 and 3bfe393 remove them. 112ce5f has none, and no later commit reintroduces them. |
| a grep of all 18 commits outside CLAUDE.md finds only the conventions repo's name | task_plan.md:25-29 | Holds, and lines 22-23 scope it to its term list. Reproduced: blobs hit only `dev/dev.R:2` (all 18 commits). Commit messages on `main` hit only the three sync trailers. |
| the commit messages are public-safe | findings.md:24; #6 Decisions | Holds: no residue token and no private repo name beyond the accepted trailer, on `main` or the branch. |
| #1, #2, #4 clean; #3, #5 carry only the R&D pointer | task_plan.md:38-41; findings.md:24 ("the other issue and PR bodies and revisions") | Holds. All bodies, revisions, comments, reviews and review comments were fetched through GraphQL. Private repo names appear only in #3/#5's R&D cross-reference and in #6's first revision. No residue token appears anywhere. |
| the remote branches and `refs/pull/*/head` are clean | task_plan.md:43, :47-48 | Fails for history (finding 2). |
| a credential-shaped grep of all 18 commits finds only test placeholders and env-var reads | task_plan.md:48-49; review-plan.md Gap 4 | Holds. Re-run over every commit on every ref: env-var reads, documentation placeholders and test literals only. |
| all 20 Actions runs (19 logs, 172,619 lines) hold no private reference | task_plan.md:50-51; findings.md:24; review-plan.md Gap 1 | Holds. Reproduced 172,619 lines across the 20 runs. No residue token (two numeric hits were timestamp digits) and no private repo name. Every run is on 112ce5f, 9852c23 or later, never on a residue commit. |
| no secrets, variables, deploy keys, webhooks, rulesets, forks, artifacts or release assets; one collaborator; token `read`; `pull_request` triggers | task_plan.md:44-47; review-plan.md Blocker | Holds (each read through `gh api` today). The wiki is still on, as planned. No notes refs on the remote. |
| #6's earlier revision is deleted / will be deleted / is waived | task_plan.md:55-56, :60-62, Phase 2; #6 body; findings.md:18, :31; progress.md:8 | Inconsistent, and the revision is live with private references (finding 1). |
| a repo written as public from its first commit | #6 Proposed solution; findings.md:16 | Restates the disproved premise (finding 2). |
| findings.md copies #6's live body | findings.md:7-32 | Holds: identical apart from one trailing blank line. |

## Notes, not findings

- `planning/active/review-round2.md:23` says the conventions repo is not named in `planning/`, and names it in that sentence. As a result, the branch tip now carries the conventions repo's bare name in a tracked planning file, the very thing round 1's fix removed. The sentence was true when round 2 ran its check and false once the file holding it was written: text written after a scan, which Phase 3's box ("Read the PR body and the archived planning files ... before pushing") exists to catch. The name discloses nothing the generated CLAUDE.md does not already carry.
- `task_plan.md:55` says "the one earlier revision". #6 now has three earlier revisions. Only the first carries private references; the later two carry superseded claims (for example, "every file in the history is public-safe") and no private fact.
