# Progress — Judge every mergin CLI call by its effect, not the exit code (#4)

## Session 2026-11-29

- Plan-mode exploration — phases approved by user
- Created branch `4-judge-every-mergin-cli-call-by-its-effec` off origin/main
- Scaffolded PWF baseline from issue #4 with approved phases
- Next: start Phase 1

## Phases 1-8, 2026-11-29

- Phase 1, fake Mergin covers pull, status, remove, share-add, collaborators, projects-list: c4823d4
- Phase 2, `mm_pull()` verdict: 6d4aee5
- Phase 3, `mm_status()` verdict: 1492ad2
- Phase 4, `mm_collaborators()` through the helper; plan review folded into the plan (review-plan.md); fake state merge fixed: e766937
- Phase 4b, review corrections (helper `MERGIN_URL`, pull success and finished lines, server behind, one-slash names): f1b9acf
- Phase 5, `mm_share()` read back, `editor`: c0ec9ea
- Phase 5b, live probe of remove and the listing (findings.md)
- Phase 6, `mm_remove()` verdict: affeab1
- Phase 7, live run of the finished functions: 6bca83a
- Phase 8, docs (CLAUDE.md, NEWS, vignette, research, issue #4 body Decisions): 74d496f
- Validation: full suite 518 passing; restore-the-bug table, 17 rows red (findings.md)
- Next: `/code-check branch` rounds, then archive and PR

## Code-check, 2026-11-30

- Round 1: one finding (the pre-pull read went by name, the client's v2 pull by id), fixed in c0ca2f3
- Rounds 2 and 3: clean; round 3 traced round 1's mechanism over 12 places, all hold
- Verdict: clean after 3 rounds, no inside-a-fix finding, reviewed c0ca2f3 (review-verdict.md)
- Next: archive, PR
