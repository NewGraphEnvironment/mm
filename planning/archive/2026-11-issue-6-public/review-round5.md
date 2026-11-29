## Checklist read

- code-check-python.md: in full.
- code-check.md: the prose of all 14 H3s under `## Mechanisms`, table rows skipped (the file header too); the standalone rules were not opened because none names a tool or shape this diff uses.
- code-check-r.md, read by heading (5): "`R CMD build` ships every top-level directory not in `.Rbuildignore`", "`.Rbuildignore` has no comment syntax — every line is a live regex", "Under `R CMD check`, tests run from a temp dir against the INSTALLED package", "A duplicate knitr chunk label fails the build, and reading the diff will not find it", "`R CMD check` rejects a filename containing a space". All other headings skipped (about 145), as the diff touches none of their tools.
- code-check-shell.md: no section read. The diff carries no shell, sed, git or `gh` code (all headings skipped).
- code-check-spatial.md: no section read. The diff carries no terra, sf, GDAL or bcdata code (all headings skipped).

The index, diff and changed files were read from file.

## Clean

No issues found.

What was checked, and how:

- **Claims in the README opening, Title and Description, checked against the code.**
  - create / download / pull / push / sync: each is an exported function in R/mm.R.
  - "version history and each version's changeset, including which client pushed it": `mm_history()`, plus `mm_changeset()`'s `user_agent` attribute (R/mm.R:1477-1510). The mobile app / QGIS plugin / script reading comes from eae3f39, which checked it against the server.
  - list workspaces, projects and files: `mm_workspaces()`, `mm_list()`, `mm_files()`.
  - "read one file at a given version without downloading the project": `mm_file_get()` fetches only that file through `mm_download_file()`. Its rebuilt-GeoPackage path fetches one more file, the previous version, and still never the whole project.
  - "judges a create, download, push or sync by its effect": the list leaves out pull, remove, status, share and collaborators, which matches CLAUDE.md's rule that those still trust the exit code.
- **Leftover references to the old vignette name or URL.** A grep of the repo, `docs/` and `.git` excluded, finds only the new redirect entry and the updated README link. No test, roxygen, NEWS or workflow names `mm.Rmd`, `articles/mm` or `vignette("mm")`.
- **pkgdown 2.2.0.** Built the commit's tree (`git archive b4eb3dc`, CLAUDE.md removed, as CI does) in the scratchpad.
  - `build_site()` exited 0. It wrote `articles/getting-started.html` and a redirect page at `articles/mm.html` with a meta refresh and a canonical link to the new URL.
  - The navbar shows an "Articles" dropdown holding the one article, and no "Get started" link.
  - The root pages are 404, authors, index, LICENSE and LICENSE-text, all in the shared workflow's default allowed-pages. The redirect sits under `articles/`, which that gate does not scan.
- **R CMD build.** The vignette step ran ("creating vignettes ... OK"), and the tarball holds `inst/doc/getting-started.{html,R,Rmd}`.
- **DESCRIPTION.** The Title is 63 characters and already in title case (`tools::toTitleCase` returns it unchanged). The GitHub About matches the README tagline, apart from the tagline's final period.
- **Private facts.** The diff and the commit message add no client, host, person or private repository.
