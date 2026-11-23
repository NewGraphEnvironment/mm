# Changelog

## mm 0.0.0.9000 (development version)

- First version of the client: create, download, pull, push and sync a
  Mergin Maps project; read its history, changesets and conflicts; list
  workspaces, projects, files and collaborators; fetch one file at a
  version without cloning; share and remove; and check the Python stack
  with
  [`mm_healthcheck()`](https://www.newgraphenvironment.com/mm/reference/mm_healthcheck.md).
  Each operation is judged by its effect on disk or on the server, not
  by the client’s exit code
  ([\#1](https://github.com/NewGraphEnvironment/mm/issues/1)).
