# Code-check round 4 (closing enumeration): branch 6-make-the-repo-public-to-match-its-pkgdow vs origin/main (7dc41ca)

Measured 2026-11-28 against branch tip 47fc827, `origin/main` 7dc41ca (fetched first), the remote's
refs as `git ls-remote` lists them, GitHub's REST and GraphQL APIs, and logged-out HTTP. Read-only.
Private facts are referred to by kind, never by value.

## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms` (`|` table rows and `<!-- evidence -->` blocks skipped), plus "Documentation Staleness" and "A link to a repo-hosted artifact must be *tracked*, not merely present". The other headings under `## Rules that stand alone`, Security and Spreadsheets and PDFs were not read (about 20): the diff holds no code, secret, config loader or spreadsheet.
- code-check-r.md: "`R CMD build` ships every top-level directory not in `.Rbuildignore`" and "`R CMD build` ships the `.git` FILE when you build from a worktree" (both checked against `.Rbuildignore`). 132 of 134 headings not read.
- code-check-shell.md: "`git diff a..b` compares TIPS; a change on `a` shows up as the branch's", "Git plumbing calls whose default answers a different question", "A failed `git fetch` leaves the comparison you make next reading stale refs", "`gh api` prints an HTTP error's body on stdout and exits 1, ignoring `--jq`" (the git and gh calls this enumeration makes). 71 of 75 headings not read.
- code-check-spatial.md: no sections read (no spatial code in the diff); 99 headings not read.
- Index, diff and changed files read from file.

## How the set was built

Every sentence or bullet in `task_plan.md`, `findings.md`, `progress.md` and `review-plan.md` that
states a fact about the repo, its history, refs, GitHub settings, issues and PRs, logs, a count or an
owner decision; every such line of #6's live body; `CLAUDE.md:1-15`; `dev/dev.R:1-4`; and one row per
`review-round*.md` for private facts. Plan steps that state no fact (what will be done) are left out.
Instruments used throughout: a word-bounded scan for the org's 79 private repo names (80 private repos
read through `gh api user/repos`, less mm), with names that are ordinary English words in context
judged by reading the hit; a token list built from the lines that f4e23f7 and 3bfe393 removed
(handles, workspace ids, project and layer names, the machine-tools comment), called "residue tokens"
below; and a path/host pattern (home paths, the owner's login, host labels, ports).

## Enumeration (106 members)

| file:line | claim | measured by | verdict |
|---|---|---|---|
| task_plan.md:3-4 | site public, 200, no password field | `curl -L` of the site: 200; `type="password"` count 0 | holds |
| task_plan.md:4 | repo still private | `gh api repos/.../mm` `.visibility` = private; logged-out `github.com/.../mm` = 404 | holds |
| task_plan.md:4 | the release note links both | external draft, not in any repo surface read | not measurable here; owner's statement |
| task_plan.md:6 | branch off origin/main (7dc41ca) | `git merge-base HEAD origin/main` = 7dc41ca | holds |
| task_plan.md:6-7 | written as `pre-public` from its first commit | `git show 112ce5f:.claude/visibility` = pre-public; root commit is 112ce5f; file added there | holds |
| task_plan.md:7-8 | current tree public-safe; history not | residue tokens at HEAD: 0 files; private names outside CLAUDE.md at HEAD: 0; residue in 95591c2, e7361e2, f4e23f7 | holds (the remaining `data_field/2023/archive/` layout and a `tracking_layer` table name are generic: the latter is Mergin's default tracking layer) |
| task_plan.md:13-15 | flip procedure: no comms/, setting plus --public-clean, every body read first | conventions text in CLAUDE.md (feature-workflow, public-repo rule) | holds as cited |
| task_plan.md:16-17 | "The first commit's tests, roxygen and comments carried" the residue | `git log --reverse origin/main`: root 112ce5f "Package scaffold" has 0 residue files; residue first appears in 95591c2, the second commit | **false** (finding 1) |
| task_plan.md:17-19 | the kinds: handles with workspace ids, project names (one with an agency abbreviation), form-layer names, a machine-tools comment | removed lines of f4e23f7 and 3bfe393 | holds (a non-exhaustive list; it carries no "only") |
| task_plan.md:19 | two later commits replaced them | residue files: f4e23f7 4, 3bfe393 0, every later commit 0 | holds |
| task_plan.md:19-20 | tip clean, every `gh-pages` commit clean (per term) | residue tokens over all 6 `gh-pages` commits: only the generic directory layout and a base64 coincidence in the favicon | holds |
| task_plan.md:20-22 | old commits reachable from main, v0.1.0, refs/pull/3/head, refs/pull/5/head | `git merge-base --is-ancestor 95591c2` against each remote ref: 0 for all four; 1 for gh-pages | holds |
| task_plan.md:22 | GitHub does not let a user delete PR refs | GitHub's documented behaviour (pull refs are read-only); not probed by a write | holds (external fact) |
| task_plan.md:22-23 | the scan's term list could not see a handle, project name or id | its stated terms vs the residue kinds | holds (scope statement) |
| task_plan.md:23-24 | owner decided: published as is | recorded owner word | holds as a record (accepted) |
| task_plan.md:25-26 | private-reference scan root..HEAD: 0 added, 0 standing | the conventions tool not re-run; equivalent scan of all 18 main commits finds only the bare name the tool admits | holds (approximated) |
| task_plan.md:26-29 | grep of all 18 commits outside CLAUDE.md for 79 names finds only the conventions repo's name, "in the CLAUDE.md-sync commit trailers" and `dev/dev.R:2` | 18 commits ✓; 79 names ✓; blobs: only `dev/dev.R` (all 18) ✓; messages: one commit, 7dc41ca, names it in its subject, body and a `Source:` line; `git log --format=%(trailers)` finds no trailer naming it; the other CLAUDE.md-touching commits name it nowhere | **wider than its check**: one commit, not trailers of several (finding 2) |
| task_plan.md:30 | all 8 historical versions scan CLEAN below the marker | `git log origin/main -- CLAUDE.md` = 8; each version: 0 private names by URL, 0 by `name#N` | holds (the branch adds 2 versions; both also 0) |
| task_plan.md:31-32 | generated text names a few private repos by bare name, never URL or `name#N` | per version: 3 private repos at HEAD (the conventions repo and two others), 5 before this branch's sync | holds |
| task_plan.md:32-33 | public drift's synced CLAUDE.md carries the same text | drift's CLAUDE.md via `gh api`: carries every private name mm's carries, at the same counts bar one (one sync behind) | holds |
| task_plan.md:33-34 | above-marker scan reports only the self-reference | each version above the marker: 0 private names | holds |
| task_plan.md:34 | lines 13-15 say "pre-public … private for now" | `origin/main:CLAUDE.md` | holds, under the dated exploration heading (reworded on this branch) |
| task_plan.md:35 | no comms/ | `git ls-tree -d` of every commit on main and the branch | holds |
| task_plan.md:35 | Pages serves from gh-pages | `gh api .../pages`: `gh-pages` at `/`, public | holds |
| task_plan.md:36 | CLAUDE.html 404 on the site | curl: 404 (CLAUDE.md also 404) | holds |
| task_plan.md:36-37 | flows and new_graphiti public, so CI keeps working | both `public`; workflows call only flows; hex URL is new_graphiti | holds |
| task_plan.md:38 | #1–#6 read with GraphQL, incl. revisions and renames | GraphQL: issues 1, 2, 4, 6; PRs 3, 5; no higher number | holds |
| task_plan.md:39 | #1, #2, #4, revisions and #4's rename clean | bodies, revisions, comments, rename titles: 0 private names, 0 residue, 0 paths | holds |
| task_plan.md:40-41 | #3, #5 carry only the R&D cross-reference | each body: one private name, on the R&D tracking line; #5's revisions the same | holds (accepted) |
| task_plan.md:42 | #6's first body carried private references; no edits or comments then | first `userContentEdits` node (20:55:37Z = createdAt): private names present; comments 0 | holds |
| task_plan.md:43 | v0.1.0 release notes and tips of main and gh-pages clean | release description and tip trees: 0 private names, 0 residue | holds |
| task_plan.md:44-46 | no secrets, variables, deploy keys, webhooks, rulesets, forks, artifacts, release assets | `gh api` each: 0 | holds |
| task_plan.md:46 | workflows on pull_request, not pull_request_target | `.github/workflows/*` | holds |
| task_plan.md:46 | no git notes | `git ls-remote origin 'refs/notes/*'`: 0 | holds |
| task_plan.md:47 | wiki enabled and empty | `has_wiki` true; the wiki's git repo does not exist | holds |
| task_plan.md:47-48 | 6 gh-pages commits and PR refs' tip trees clean; both PR refs ancestors of main, history carries the residue | `git rev-list origin/gh-pages` = 6; tips 9852c23, f12e870: 0 residue; `--is-ancestor` of main: 0 for both | holds |
| task_plan.md:48-49 | credential-shaped grep of 18 commits: only placeholders and env reads | token, key and password patterns over every main commit | holds |
| task_plan.md:49 | issue event payloads carry the current body | `gh api repos/.../events` IssuesEvent `opened` for #6: body equals the live body | holds |
| task_plan.md:50-51 | 20 runs, 19 logs, 172,619 lines, one cancelled run has no log, no private reference | `gh run list` = 20 (2 cancelled); 19 logs downloaded, 172,619 lines; one cancelled run: "log not found"; 79 names: 0; residue/path hits: 8, all timestamp digits | holds |
| task_plan.md:55-57 | owner to delete the first revision (20:55:37Z), the only earlier revision with private references | 5 `userContentEdits`; scan and diff of each: only 20:55:37Z holds private facts; `deletedAt` null | holds (decision recorded) |
| task_plan.md:57 | the number and the branch stay | issue #6 open; branch name unchanged | holds |
| task_plan.md:58-60 | flip after merge; every writer treats pre-public and public alike | probe of the conventions tooling's visibility reads (gh-pr-push, gh-pr-merge, backlog skills): each treats the two alike; not every writer read | holds as far as sampled |
| task_plan.md:61-64 | history answer covered the git history; #6's revision asked separately | consistent with Owed :109 and #6 Plan step 2 | holds |
| task_plan.md:65-68 | `Relates to #6`; wiki off at the flip; a public wiki is editable by any user unless restricted | GitHub's wiki access rules | holds |
| task_plan.md:69-70 | `dev/dev.R:2` reworded | diff | holds |
| task_plan.md:70-72 | the trailers stay; "every public NGE repo carries the same trailer" | commit search over the org: 32 public repos (of 149) appear in the first 1,000 matching commits; 8 public repos outside that set checked by API carry neither the commit nor a CLAUDE.md | **false as quantified** (finding 2) |
| task_plan.md:76-82 | --public-clean details; template filed upstream; settings.json committed; push and flip commands not acted on | upstream issue in the conventions repo exists (opened 22:31Z, titled for the missing templates); 314ef84 adds `.claude/settings.json`; no remote branch; repo still private | holds |
| task_plan.md:83-85 | CLAUDE.md opening reworded, rule kept | `CLAUDE.md:13-14` | holds |
| task_plan.md:86 | dev.R:2 names the checklist in words | `dev/dev.R:2`; no private name in `dev/` at HEAD | holds |
| task_plan.md:87-88 | no comms/; rendered scan CLEAN; above-marker only the self-reference; 0 added, 0 standing | equivalents above | holds (approximated) |
| task_plan.md:92-94 | #6 rewritten with no repo, path or person named | live body: 0 private names, 0 paths, 0 of the first revision's private terms | holds |
| task_plan.md:95 | #6 Decisions: marker at merge, flip after | live body line 20 | holds |
| task_plan.md:96-97 | owner asked; not yet done | `deletedAt` null on the 20:55:37Z node | holds |
| task_plan.md:104-105 | no `Bump:`, nothing user-facing changes | `.Rbuildignore` lists `.claude`, `CLAUDE.md`, `dev`, `planning` | holds |
| task_plan.md:126 | no R code changes | diff: one comment line in `dev/dev.R` | holds |
| findings.md:5 | body rewritten 2026-11-28; first body leaked | `lastEditedAt`, first revision scan | holds |
| findings.md:7-32 | copy of #6's live body | diff against `gh issue view 6`: identical bar one trailing blank line | holds |
| findings.md:11 | site, visibility, release note | as task_plan.md:3-4 | holds (note unmeasured) |
| findings.md:15 | marked pre-public from its first commit | as task_plan.md:6-7 | holds |
| findings.md:17 | CLAUDE.md and visibility read public | `.claude/visibility` = public; `CLAUDE.md:13` | holds |
| findings.md:24 | tree, messages, CLAUDE.md versions, logs, other bodies public-safe; first body not | the rows above; every allowance is an accepted one | holds |
| findings.md:25 | "The first commit's tests, docs and comments carried" the residue; two later commits replaced it; reachable from main, tag, PR refs; owner decided | as task_plan.md:16-24 | **false** in its first clause (finding 1); rest holds |
| findings.md:26 | visibility switches after the merge | plan, consistent with task_plan.md:58 | holds |
| findings.md:30-32 | plan: branch work done; body rewritten | branch diff; live body | holds |
| findings.md:38 | FileNotFoundError; published tree lacks templates; filed; same content | upstream issue's title and body; `.claude/settings.json` content | holds |
| progress.md:5 | phases approved by the user | owner decision | not measurable here; record |
| progress.md:6 | branch created off origin/main | merge-base | holds |
| progress.md:7 | PWF baseline scaffolded | 30b3005 | holds |
| progress.md:8 | #6 rewritten; first revision awaits the owner | live body; `deletedAt` null | holds |
| progress.md:9 | "Next: start Phase 1" | task_plan.md Phases 1 and 2 ticked; 314ef84, 0dbd607 and the #6 edits landed; progress.md has no Phase 1 or 2 entry | **false** now (finding 3) |
| review-plan.md:3 | spawned 22:30Z, delivered after the baseline | 30b3005 at 22:30:02Z; review folded in 0b5f30a at 23:09Z | holds |
| review-plan.md:8-11 | Blocker list: 0 secrets etc., main unprotected, one collaborator, token `read`, Pages public from gh-pages, no wiki content, no notes | `gh api` each | holds |
| review-plan.md:15-16 | Gap 1: 20 runs, 19 logs, 172,619 lines | as task_plan.md:50-51 | holds |
| review-plan.md:17 | Gap 2 folded | task_plan.md:79-80 | holds |
| review-plan.md:18-20 | Gap 3 folded: leak cut to one line; Phase 3 reads before push | task_plan.md:42, :102-103 | holds |
| review-plan.md:21-23 | Gap 4 credential grep | as task_plan.md:48-49 | holds |
| review-plan.md:24 | Gap 5 wiki off at the flip | task_plan.md:67, :113 | holds |
| review-plan.md:28-29 | Ordering 1: "Confirm the revision deletion before the PR … folded into Phase 2's box" | task_plan.md:96-97 records the deletion as not done and owed before the flip, after the merge; Owed :109 offers the owner's word, not a refile | **wider than its check** (finding 4) |
| review-plan.md:30-31 | Ordering 2 folded: `Relates to #6` | task_plan.md:65-66, :104 | holds |
| review-plan.md:32-33 | Ordering 3 folded into plan and #6 Decisions | task_plan.md:58; #6 line 20 | holds |
| review-plan.md:37-38 | Assumption 1: proof is `deletedAt` set and `diff` null | task_plan.md:110-111 | holds |
| review-plan.md:39 | Assumption 2: event payloads show the current body | as task_plan.md:49 | holds |
| review-plan.md:40-43 | Assumption 3: refs scanned; PR heads ancestors of main; residue in their history | as task_plan.md:20-22, :47-48 | holds |
| review-plan.md:44 | Assumption 4: the conventions repo's name in commit messages is in public repos' history | at least 32 public repos carry the sync commit | holds |
| review-plan.md:45-46 | Assumption 5: --public-clean neither refuses nor pushes on a branch | no remote branch; repo private | holds as far as observable |
| review-plan.md:50-52 | Acceptance folded | task_plan.md:114-119 | holds |
| #6 body:1 | the repo the site points to returns 404 | logged-out curl: 404 | holds |
| #6 body:5 | site public, repo private | as task_plan.md:3-4 | holds |
| #6 body:9 | a repo marked pre-public from its first commit | as task_plan.md:6-7 | holds |
| #6 body:11 | --public-clean makes CLAUDE.md and visibility read public | branch HEAD | holds |
| #6 body:12 | earlier revisions read; leaked revision deleted | step, not yet done; recorded as owed | holds as a step |
| #6 body:18 | checked public-safe list | as findings.md:24 | holds |
| #6 body:19 | "The first commit's tests, docs and comments carried" the residue | as task_plan.md:16-17 | **false** in its first clause (finding 1) |
| #6 body:20 | visibility switches after the merge | plan | holds |
| #6 body:24-26 | plan steps done or pending as stated | branch diff; `deletedAt` null | holds |
| CLAUDE.md:1-4 | wraps the `mergin` CLI and its Python library | unchanged by the branch; `R/`, `inst/python` | holds |
| CLAUDE.md:8 | repository name | self-reference | holds (accepted) |
| CLAUDE.md:10-11 | version in DESCRIPTION; MIT | DESCRIPTION `License: MIT + file LICENSE` | holds |
| CLAUDE.md:13 | "This repo is public (`.claude/visibility`)" | marker = public; GitHub reads private until the flip, the window task_plan.md:58-60 records | holds as the marker's reading (accepted window) |
| CLAUDE.md:13-14 | code, tests, commits, issues, PRs and this file name no client, project, host or private repo | a rule carried from main; as a description its exceptions are the accepted history residue and generated bare names | holds as a rule (accepted) |
| dev/dev.R:1 | run interactively and once | comment | holds |
| dev/dev.R:2 | written to the org's R package scaffold checklist | the "Scaffold checklist" in the R package conventions | holds |
| dev/dev.R:3-4 | DESCRIPTION, MIT, testthat 3e, NEWS.md, pkgdown, two flows workflows, hex sticker script | `Config/testthat/edition: 3`; NEWS.md; two workflow files calling flows; `data-raw/make_hexsticker.R` | holds |
| review-round1.md | quotes no private fact | 79 names, residue tokens, paths, the first revision's private terms: 0; repos it names as public are public | holds |
| review-round2.md | quotes no private fact | same scan: 0 (the residue described by kind only) | holds |
| review-round3.md | quotes no private fact | same scan: 0 (the first revision described by kind only) | holds |

## Findings

- **[severity: fragile]** `planning/active/task_plan.md:16-17`, `planning/active/findings.md:25`, and #6's live body, `## Decisions` second bullet — each says the residue came from "the first commit". The repo's first commit is 112ce5f ("Package scaffold"), which holds none of it. The residue arrives in 95591c2, the second commit, and stays in e7361e2 and f4e23f7 until 3bfe393. The same documents use "its first commit" for 112ce5f a few lines earlier (`task_plan.md:6-7`, `findings.md:15`, #6 line 9: "marked pre-public from its first commit"), so in one record the phrase names two different commits. #6's body is public at the flip, so a reader who checks the root commit finds nothing there. Fix: "the second commit (95591c2)" or "the commit that added the client", in all three places.
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (a compression that gained a claim the source does not hold)

- **[severity: fragile]** `planning/active/task_plan.md:27-28` and `:70-72` — two widenings of the same check. (a) "in the CLAUDE.md-sync commit trailers": on `main` the conventions repo is named in one commit message, 7dc41ca's (its subject, body and a `Source:` line). `git log --format=%(trailers)` finds no trailer naming it, and the other commits that touch CLAUDE.md name it nowhere. (b) "every public NGE repo carries the same trailer": the org's commit search finds the sync commit in 32 of 149 public repos within its 1,000-result cap. Eight public repos outside that set, checked one by one, have neither the commit nor a CLAUDE.md. The decision to keep the message stands (accepted). The sentences that justify it state more than was measured. Fix: "one sync commit's message (7dc41ca) names it, as the synced public repos' history does (drift among them)".
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (a quantifier with no per-member evidence); code-check.md "A proxy is not the property"

- **[severity: fragile]** `planning/active/progress.md:9` — "Next: start Phase 1" while `task_plan.md` has every Phase 1 and Phase 2 box ticked and the work has landed (314ef84, 0dbd607, #6's edits up to 23:36:22Z). progress.md has no entry for either phase or their commits. The planning convention asks for one entry per phase with commit refs, and the file is archived and published as the record. Fix: add Phase 1 and Phase 2 entries with their commits before `/planning-archive`. The Validation box "PWF checkboxes match landed work" is the place to check it.
  - **Rule:** none (planning convention, Atomic Commits / progress.md format)

- **[severity: fragile]** `planning/active/review-plan.md:28-29` — Ordering 1 is recorded as "**folded** into Phase 2's box": confirm the revision deletion before the PR, because the fallback (refile) changes the number. Phase 2's box (`task_plan.md:96-97`) does not confirm it before the PR. It records the deletion as not done and owed before the flip, which comes after the merge (`task_plan.md:109`). The fallback is now the owner's word that the revision may stay, not a refile, so the constraint the finding raised no longer applies. The verdict says the plan adopted something it superseded. Fix: record the verdict as superseded ("the number stays either way; the deletion or the owner's word is owed before the flip").
  - **Rule:** code-check.md "A guard's scope, escape hatches, and remedies" (a verdict written wider than the check behind it)

No new private fact is written by this branch's tree: the 79-name, residue-token, path/host and
first-revision-term scans of every file under `planning/active/`, `dev/` and `.claude/` at HEAD
return 0. (The conventions repo's bare name is in two intermediate branch commits' copies of
`review-round2.md` and one of `task_plan.md`, removed by the tip; same accepted class as the
generated text.)
