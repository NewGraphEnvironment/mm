## Outcome

Prepared mm to go public (#6). `/claude-md-init --public-clean` set `.claude/visibility` to
`public`, rebuilt CLAUDE.md from public-safe conventions and committed
`.claude/settings.json`. CLAUDE.md's opening and one `dev/dev.R` comment were reworded, and
#6's body was rewritten in public terms. The scans of the tip came back clean: the private-reference
scan, the CLAUDE.md render, all 20 Actions logs, the issue and PR bodies and revisions, the
GitHub settings and all 6 `gh-pages` commits. Code-check round 2 found what the term-list scans could not see:
commit 95591c2 had put real-world Mergin account handles, workspace ids, project names and
layer names into tests and docs, which two later commits replaced. The owner chose to publish
the history as it is. What was learned: a scan's verdict holds only for the terms and refs it
searched. Rounds 2 to 4 each found a claim written wider than its check, and the loop ended on
an enumeration of 106 claims, 4 of which were corrected. The flip itself waits for the owner's
go after the merge.

## Owed

- Before the flip: #6's first revision deleted by the owner in the web UI, or the owner's word
  that it may stay. Proof of a deletion: that GraphQL `userContentEdits` node has `deletedAt`
  set and `diff` null
- On the owner's go after the merge: `gh repo edit NewGraphEnvironment/mm --visibility public
  --accept-visibility-change-consequences`, and `--enable-wiki=false`
- Logged-out checks, retried once against a cached 404: `curl` without a token returns 200
  for the repo page, `api.github.com/repos/...`, `raw.githubusercontent.com/.../main/DESCRIPTION`,
  and `codeload.github.com` tarballs of `main` and `refs/tags/v0.1.0`; the site still 200
- A stranger's install: `pak::pak("NewGraphEnvironment/mm")` into a temporary library where
  `gh::gh_token()` returns `""` (HOME and git config pointed away from the credential helper)
- Re-run the above-marker CLAUDE.md scan: the self-reference hit clears
- Read the secret-scanning alerts GitHub turns on for a public repo
- Mark #6 done by hand once the checks pass
- Tell the owner the Mergin Maps note can go out (in chat only)

Closed by: PR (see `/gh-pr-push`), relating to #6
