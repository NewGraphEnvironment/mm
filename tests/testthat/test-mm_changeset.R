# mm_changeset() against the fake Mergin: the per-file changes, and the
# version-level fields the record carries beside them.

set_version <- function(fk, i, ...) {
  st <- fk$read()
  st$server[[i]] <- utils::modifyList(st$server[[i]], list(...))
  jsonlite::write_json(st, fk$state, auto_unbox = TRUE)
}

test_that("a changeset keeps the client that pushed the version", {
  fk <- local_fake_mergin(server_versions = 2)
  set_version(fk, 2, user_agent = "Python-client/0.14.2 (Darwin/24.6.0)",
              created = "2026-11-20T10:00:00Z")
  cs <- mm_changeset("ns/p", "v2")
  expect_equal(attr(cs, "user_agent"), "Python-client/0.14.2 (Darwin/24.6.0)")
  expect_equal(attr(cs, "author"), "me")
  expect_equal(attr(cs, "created"),
               as.POSIXct("2026-11-20 10:00:00", tz = "UTC"))
  expect_equal(cs$path, "base2")
  expect_equal(cs$change, "added")
})

test_that("a record with no client string gives NA, not an error", {
  fk <- local_fake_mergin(server_versions = 1)
  cs <- mm_changeset("ns/p", "v1")
  expect_identical(attr(cs, "user_agent"), NA_character_)
})

test_that("an update pushed as a geodiff says so, with its summary", {
  fk <- local_fake_mergin(server_versions = 2)
  set_version(fk, 2, diffs = list(list(
    path = "form.gpkg",
    summary = list(list(table = "form", insert = 3, update = 1, delete = 0))
  )))
  cs <- mm_changeset("ns/p", "v2")
  upd <- cs[cs$change == "updated", ]
  expect_equal(upd$path, "form.gpkg")
  expect_true(upd$diff)
  expect_equal(upd$geodiff[[1]],
               tibble::tibble(table = "form", insert = 3, update = 1,
                              delete = 0))
  added <- cs[cs$change == "added", ]
  expect_false(added$diff)
  expect_null(added$geodiff[[1]])
})

test_that("an empty changeset has the same columns as a full one", {
  empty <- mm_changes_to_tibble(list(), "ns/p", "v1")
  full <- mm_changes_to_tibble(
    list(added = list(list(path = "a", size = 1, checksum = "c",
                           mtime = "2026-11-19T00:00:00Z"))),
    "ns/p", "v1"
  )
  expect_equal(names(empty), names(full))
  expect_equal(vapply(empty, function(x) class(x)[[1]], ""),
               vapply(full, function(x) class(x)[[1]], ""))
})
