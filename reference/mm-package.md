# mm: Sync, Version History and File Reads for 'Mergin Maps' Projects

Moves data between R and 'Mergin Maps', an app for collecting data in
the field on phones and tablets: create, download, pull, push and sync a
project, read its version history and each version's changeset,
including which client pushed it, list workspaces, projects and files,
and read one file at a given version without downloading the project.
Wraps the 'mergin' command-line client and its 'Python' library. The
exit code of a 'mergin' command is never taken as the verdict: each
command is judged by its effect on disk or on the server, or, for a
status, by the headings of the report it printed. Version history,
changesets, listings, single files and collaborators are read through a
bundled 'Python' helper instead of the command-line client. Under active
development.

## See also

Useful links:

- <https://github.com/NewGraphEnvironment/mm>

- <https://www.newgraphenvironment.com/mm/>

- Report bugs at <https://github.com/NewGraphEnvironment/mm/issues>

## Author

**Maintainer**: Allan Irvine <al@newgraphenvironment.com>
([ORCID](https://orcid.org/0000-0002-3495-2128)) (New Graph Environment
Ltd.)

Other contributors:

- New Graph Environment Ltd. \[copyright holder, funder\]
