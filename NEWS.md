# mm 0.1.0

First release: an R client for Mergin Maps. Create, download, pull, push and
sync a project; read its history, changesets and conflicts; list workspaces,
projects, files and collaborators; fetch one file at a version without cloning;
share and remove; check the Python stack with `mm_healthcheck()`. A create,
download, push or sync is judged by its effect on disk or on the server, not by
the client's exit code (#1). See the [reference](https://www.newgraphenvironment.com/mm/reference/) for
every function.

Since the first development version (#2):

* `mm_changeset()` keeps three fields the version record carries about the
  version itself, as attributes: `user_agent` (the client that pushed it),
  `author` and `created`. Two new columns say which updates were pushed as a
  geodiff and, where the changeset carries a summary, that diff's per-table
  row counts.
* `mm_file_get()` accepts a GeoPackage the server rebuilt from geodiffs at a
  version that changed the file, even where the server's history of the file no
  longer reaches it. It looked the change up only in that history, which covers
  a path only from its latest add or removal, and refused the file. A version
  the history does not reach and which did not change the file is still
  refused, with a message saying so.
* `mm_local_version()` is exported, and `mm_workspace_usage()` is new: a
  workspace's storage against its quota.
