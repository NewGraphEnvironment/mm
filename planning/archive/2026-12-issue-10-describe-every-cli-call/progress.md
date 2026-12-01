# Progress — Say in DESCRIPTION and the README that every CLI call is judged by its effect (#10)

## Session 2026-12-01

- Plan-mode exploration — phases approved by user
- Created branch `10-say-in-description-and-the-readme-that-e` off origin/main
- Scaffolded PWF baseline from issue #10 with approved phases
- Next: start Phase 1

## Phase 1, 2026-12-01

- Completed: reworded the DESCRIPTION Description and the README opening to say every call to the client is judged by its effect, and that collaborators are read through the bundled helper; NEWS bullet under a new development heading.
- The README says the helper part as its own sentence ("not from the client's printed output"), so the colon still leads into the sync example it explains.
- The grep found one more copy, `man/mm-package.Rd`, which roxygen builds from DESCRIPTION: regenerated with `devtools::document()`.
- `read.dcf()` parses the new Description; `pkgdown::check_pkgdown()` reports no problems.
- Next: `/code-check branch`, tests, then archive and PR.
- Code-check round 1: one finding, real. `mm_status()` changes nothing and is judged by its report's headings, so "every call judged by its effect on disk or on the server" was false for it. Reworded all three texts to name the status exception; dropped the README's "not from the client's printed output", which sharpened the false contrast.
- Code-check round 2: clean. Round 3: one finding, inside round 1's fix: DESCRIPTION's "each call" followed "the 'mergin' command-line client and its 'Python' library", so it read as covering the helper's library reads, which are judged by the helper's exit status and JSON. Scoped the sentence to 'mergin' commands.
- Code-check round 4 (enumeration of 15 sentence rows): one finding. The README's "Each call" still had the scope round 3 fixed in DESCRIPTION, and naming only collaborators as read through the helper made the history, changeset, listing and file reads look covered by the effect claim. Scoped the README to "Each `mergin` command" and named every read that goes through the helper, in the README, DESCRIPTION and NEWS.
- Code-check round 5: clean, with a 16-row enumeration of every sentence the branch wrote or changed and their copies in the vignette and roxygen. Loop ended by enumeration (rounds 3 and 4 found defects inside earlier fixes). Verdict in `review-verdict.md`, reviewed sha 90d9181.
- Tests: `devtools::test()` FAIL 0 | WARN 0 | SKIP 0 | PASS 522 (run on d3424b6; later commits touch only DESCRIPTION, README, NEWS, the Rd and planning/).

## Phase 2, 2026-12-01

- Completed: `/code-check branch`, five rounds; `pkgdown::check_pkgdown()` clean; DESCRIPTION passes `tools:::.check_package_description()`.
- Next: `/planning-archive`, `/gh-pr-push` with `Bump: patch`.
