# mm <img src="man/figures/logo.png" align="right" height="138" alt="mm hex sticker" />

<!-- badges: start -->
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

An R client for Mergin Maps: sync, history and file reads without cloning.

mm creates, downloads, pulls, pushes and syncs [Mergin Maps](https://merginmaps.com)
projects from R, reads a project's version history and changesets, and fetches one
file at a given version without cloning the project. The `mergin` command-line
client exits 0 when several operations fail, so mm judges a create, download, push
or sync by what it left on disk or on the server rather than by its exit code: a
sync that did not land is an error, not a green line.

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

- [Getting started](https://www.newgraphenvironment.com/mm/articles/mm.html):
  setup, credentials, create, share, sync and remove.
- [Reference](https://www.newgraphenvironment.com/mm/reference/index.html), grouped by task.

## License

MIT © New Graph Environment Ltd.
