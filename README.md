# mm <img src="man/figures/logo.png" align="right" height="138" alt="mm hex sticker" />

<!-- badges: start -->
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

Sync, version history and file reads for Mergin Maps projects, from R.

mm moves data between R and [Mergin Maps](https://merginmaps.com), an app for
collecting data in the field on phones and tablets. A script can sync a project, see
which version changed what and whether it came from the mobile app, the QGIS plugin
or another script, and read one file as it stood at a given version without downloading the
whole project. The `mergin` command-line client exits 0 when several operations
fail, so mm never takes its exit code as the verdict: a sync that did not land is an
error, not a green line. Each `mergin` command is judged by what it left on disk or on
the server, or, for a status, by the headings of the report it printed. Version
history, changesets, listings, single files and collaborators are read through a
bundled Python helper instead of the command-line client.

## Installation

```r
pak::pak("NewGraphEnvironment/mm")
```

mm calls Lutra Consulting's [mergin-client](https://github.com/MerginMaps/mergin-py-client).
Install it once, then check the whole stack:

```
uv tool install mergin-client
```

```r
mm::mm_healthcheck()
```

Credentials come from `MERGIN_USERNAME` and `MERGIN_PASSWORD`, or `MERGIN_AUTH`.

Functions change between releases while the package is experimental; see
[NEWS](NEWS.md). Once releases are tagged, pin one with
`pak::pak("NewGraphEnvironment/mm@v<version>")`.

## Example

The client uploads at most 100 changed files per version, so a large change set
needs several pushes. `mm_sync()` runs the client's sync, which pulls and pushes
until nothing local is left, then checks that the server holds the version it reports. Run here against the
package's offline test server with 150 files pending:

```r
version <- mm_sync("~/projects/demo")
#> ℹ Syncing Mergin project: '~/projects/demo'
#> ✔ Synced: '~/projects/demo' (version v3; 2 batches pushed)
```

## Learn more

- [Getting started](https://www.newgraphenvironment.com/mm/articles/getting-started.html):
  setup, credentials, create, share, sync and remove.
- [Reference](https://www.newgraphenvironment.com/mm/reference/index.html), grouped by task.

## License

MIT © New Graph Environment Ltd.
