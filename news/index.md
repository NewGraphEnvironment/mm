# Changelog

## mm (development version)

- The package description and the README now say that no `mergin` CLI
  call is judged by its exit code, as has been true since 0.2.0: each is
  judged by its effect, or, for a status, by the report’s headings. They
  also say that version history, changesets, listings, single files and
  collaborators are read through the bundled helper
  ([\#10](https://github.com/NewGraphEnvironment/mm/issues/10)).

## mm 0.2.0

- Every `mergin` CLI call is now judged by its effect, not the exit
  code, which is 0 on most failures
  ([\#4](https://github.com/NewGraphEnvironment/mm/issues/4)).
  [`mm_pull()`](https://www.newgraphenvironment.com/mm/reference/mm_pull.md)
  checks the local version against the server’s, read before the call,
  and refuses the client’s unfinished pull state;
  [`mm_status()`](https://www.newgraphenvironment.com/mm/reference/mm_status.md)
  needs the report’s headings;
  [`mm_remove()`](https://www.newgraphenvironment.com/mm/reference/mm_remove.md)
  needs the project gone from
  [`mm_list()`](https://www.newgraphenvironment.com/mm/reference/mm_list.md);
  [`mm_share()`](https://www.newgraphenvironment.com/mm/reference/mm_share.md)
  reads the grant back. Each raises where it used to report success.
- [`mm_share()`](https://www.newgraphenvironment.com/mm/reference/mm_share.md)
  grants `"editor"` (servers at 2024.4.0 or later).
- [`mm_collaborators()`](https://www.newgraphenvironment.com/mm/reference/mm_collaborators.md)
  reads the access lists through the bundled helper, so a failed read is
  an error rather than an empty table, and lists each user once at the
  highest role held.
  [`mm_pull()`](https://www.newgraphenvironment.com/mm/reference/mm_pull.md),
  [`mm_remove()`](https://www.newgraphenvironment.com/mm/reference/mm_remove.md),
  [`mm_share()`](https://www.newgraphenvironment.com/mm/reference/mm_share.md)
  and
  [`mm_collaborators()`](https://www.newgraphenvironment.com/mm/reference/mm_collaborators.md)
  now need the helper’s Python, as push and sync already did.
- The helper uses `MERGIN_URL`, as the CLI does, so its checks ask the
  server the CLI acted on.
- The package’s title and description say what it is for in one tagline,
  matching the README, and the getting-started vignette sits under an
  Articles menu on the site (its old address redirects there).

## mm 0.1.0

First release: an R client for Mergin Maps. Create, download, pull, push
and sync a project; read its history, changesets and conflicts; list
workspaces, projects, files and collaborators; fetch one file at a
version without cloning; share and remove; check the Python stack with
[`mm_healthcheck()`](https://www.newgraphenvironment.com/mm/reference/mm_healthcheck.md).
A create, download, push or sync is judged by its effect on disk or on
the server, not by the client’s exit code
([\#1](https://github.com/NewGraphEnvironment/mm/issues/1)). See the
[reference](https://www.newgraphenvironment.com/mm/reference/) for every
function.

Since the first development version
([\#2](https://github.com/NewGraphEnvironment/mm/issues/2)):

- [`mm_changeset()`](https://www.newgraphenvironment.com/mm/reference/mm_changeset.md)
  keeps three fields the version record carries about the version
  itself, as attributes: `user_agent` (the client that pushed it),
  `author` and `created`. Two new columns say which updates were pushed
  as a geodiff and, where the changeset carries a summary, that diff’s
  per-table row counts.
- [`mm_file_get()`](https://www.newgraphenvironment.com/mm/reference/mm_file_get.md)
  accepts a GeoPackage the server rebuilt from geodiffs at a version
  that changed the file, even where the server’s history of the file no
  longer reaches it. It looked the change up only in that history, which
  covers a path only from its latest add or removal, and refused the
  file. A version the history does not reach and which did not change
  the file is still refused, with a message saying so.
- [`mm_local_version()`](https://www.newgraphenvironment.com/mm/reference/mm_local_version.md)
  is exported, and
  [`mm_workspace_usage()`](https://www.newgraphenvironment.com/mm/reference/mm_workspace_usage.md)
  is new: a workspace’s storage against its quota.
