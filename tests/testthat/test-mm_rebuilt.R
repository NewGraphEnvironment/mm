# mm_file_get() on a GeoPackage the server rebuilt from diffs.
#
# The helper and the transfer are mocked; the GeoPackages are real SQLite
# files, so the integrity check and the row counts run for real.

make_db <- function(path, n) {
  con <- DBI::dbConnect(RSQLite::SQLite(), path)
  on.exit(DBI::dbDisconnect(con))
  DBI::dbWriteTable(con, "tracking_layer", data.frame(fid = seq_len(n)))
  invisible(path)
}

# A fake server: `form.gpkg` changed at v30 (whole), v31 (diff, 1 insert) and
# v40; HEAD is v33, where it did not change. `version_rows` is how many rows
# each fetched version holds; `history_diff` whether v31's change was a diff.
# `history` is the versions the server's file history lists: the real one
# covers a path only from its latest add or removal, so it can lack the
# version asked about.
local_fake_rebuilt <- function(version_rows = c(v31 = 5, v30 = 4),
                               history_diff = TRUE, file = "form.gpkg",
                               summary = list(list(table = "tracking_layer",
                                                   insert = 1, delete = 0,
                                                   update = 0)),
                               history = c("v30", "v31", "v40"),
                               env = parent.frame()) {
  calls <- new.env()
  calls$downloads <- character()
  calls$records <- character()
  entry <- function(diff) {
    e <- list(path = file, size = 1, checksum = "c",
              mtime = "2026-01-01T00:00:00Z")
    if (diff) e$diff <- list(path = paste0(file, "-diff-1"), size = 1)
    e
  }
  records <- list(
    v30 = list(changes = list(added = list(), updated = list(entry(FALSE)),
                              removed = list())),
    v31 = list(changes = list(added = list(),
                              updated = list(entry(history_diff)),
                              removed = list()),
               changesets = stats::setNames(list(list(summary = summary)),
                                            file)),
    v33 = list(changes = list(added = list(), updated = list(),
                              removed = list())),
    v40 = list(changes = list(added = list(), updated = list(entry(TRUE)),
                              removed = list()))
  )
  testthat::local_mocked_bindings(
    mm_py_json = function(args, what) {
      switch(
        args[[1]],
        "project-files" = list(version = {
          i <- match("--version", args)
          if (is.na(i)) "v33" else args[[i + 1L]]
        }, files = list(list(
          path = file, size = 1, checksum = "server_sha",
          mtime = "2026-01-01T00:00:00Z"))),
        "file-history" = lapply(history, function(v) {
          list(version = v, change = "updated", diff = v != "v30")
        }),
        "changeset" = {
          calls$records <- c(calls$records, args[[5]])
          records[[args[[5]]]]
        }
      )
    },
    mm_download_file = function(project, path, version, dest) {
      calls$downloads <- c(calls$downloads, version)
      # The HEAD read is v33; the file there is v31's.
      v <- if (version == "v33") "v31" else version
      make_db(dest, version_rows[[v]])
    },
    .package = "mm", .env = env
  )
  calls
}

test_that("a diff-rebuilt GeoPackage is accepted on integrity and row counts", {
  calls <- local_fake_rebuilt()
  out <- fs::path(withr::local_tempdir(), "got.gpkg")
  expect_message(mm_file_get("ns/p", "form.gpkg", out),
                 "rebuilt it from diffs.*v31.*v30")
  expect_true(fs::file_exists(out))
  # The previous version was fetched to count against; HEAD (v33) is not the
  # change, v31 is, and v40 lies after the pin.
  expect_equal(calls$downloads, c("v33", "v30"))
  # HEAD's record names no change to the file, so the history was asked, and
  # the record of the change it found was read for the diff and its summary.
  expect_equal(calls$records, c("v33", "v31"))
  # Nothing beside the destination: the checks ran on copies.
  expect_equal(sort(basename(fs::dir_ls(fs::path_dir(out)))), "got.gpkg")
})

test_that("row counts that do not add up are refused, and the file removed", {
  local_fake_rebuilt(version_rows = c(v31 = 9, v30 = 4))
  out <- fs::path(withr::local_tempdir(), "got.gpkg")
  expect_error(mm_file_get("ns/p", "form.gpkg", out),
               "Checksum mismatch.*holds 9 rows; v30 plus the v31 changeset gives 5")
  expect_false(fs::file_exists(out))
})

test_that("a change uploaded whole must still match its checksum", {
  local_fake_rebuilt(history_diff = FALSE)
  out <- fs::path(withr::local_tempdir(), "got.gpkg")
  expect_error(mm_file_get("ns/p", "form.gpkg", out),
               "uploaded whole at v31")
  expect_false(fs::file_exists(out))
})

test_that("a corrupt GeoPackage is refused by its integrity check", {
  local_fake_rebuilt()
  testthat::local_mocked_bindings(
    mm_download_file = function(project, path, version, dest) {
      if (version == "v33") writeLines("not a database", dest) else make_db(dest, 4)
    }
  )
  out <- fs::path(withr::local_tempdir(), "got.gpkg")
  expect_error(mm_file_get("ns/p", "form.gpkg", out),
               "Checksum mismatch")
  expect_false(fs::file_exists(out))
})

test_that("any other file type keeps the hard refusal", {
  local_fake_rebuilt(file = "notes.txt")
  testthat::local_mocked_bindings(
    mm_download_file = function(project, path, version, dest) {
      writeLines("x", dest)
    }
  )
  out <- fs::path(withr::local_tempdir(), "notes.txt")
  expect_error(mm_file_get("ns/p", "notes.txt", out),
               "not a GeoPackage")
})

test_that("a check that cannot run refuses the file rather than keeping it", {
  local_fake_rebuilt()
  testthat::local_mocked_bindings(
    mm_rebuilt_check = function(...) stop("HTTP Error: 502")
  )
  out <- fs::path(withr::local_tempdir(), "got.gpkg")
  expect_error(mm_file_get("ns/p", "form.gpkg", out),
               "could not run: HTTP Error: 502")
  expect_false(fs::file_exists(out))
})

test_that("a version that changed the file needs no history", {
  # The server's history covers a path only from its latest add or removal,
  # so it can start after the version asked about: here it lists only v40. The record of v31 itself says the change was a diff.
  calls <- local_fake_rebuilt(history = "v40")
  out <- fs::path(withr::local_tempdir(), "got.gpkg")
  expect_message(mm_file_get("ns/p", "form.gpkg", out, version = "v31"),
                 "rebuilt it from diffs.*v31.*v30")
  expect_true(fs::file_exists(out))
  expect_equal(calls$records, "v31")
  expect_equal(calls$downloads, c("v31", "v30"))
})

test_that("a history that does not reach the version is refused, and says so", {
  local_fake_rebuilt(history = "v40")
  out <- fs::path(withr::local_tempdir(), "got.gpkg")
  expect_error(mm_file_get("ns/p", "form.gpkg", out),
               "no change to form.gpkg at or before v33")
  expect_false(fs::file_exists(out))
})
