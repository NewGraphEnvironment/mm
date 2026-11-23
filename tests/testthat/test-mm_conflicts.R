# Resolving a project-level has_conflict flag to the files it is about.
#
# Nothing here touches the network: mm_files() is mocked with listings
# shaped exactly as the server sends them. The conflicted paths are the real
# ones from acme/river_survey v112, which is what makes the
# archive case below a fixture rather than an invention.

listing <- function(paths) {
  out <- tibble::tibble(
    path = paths,
    size = seq_along(paths) * 1000,
    checksum = paste0("sum", seq_along(paths)),
    mtime = as.POSIXct("2026-07-22 12:00:00", tz = "UTC") + seq_along(paths)
  )
  attr(out, "version") <- "v112"
  out
}

live_paths <- c(
  "form_vri_qa.gpkg",
  "form_vri_qa (conflicted copy, acme_user v95).gpkg",
  "form_vri_qa (conflicted copy, acme_user v108).gpkg",
  "form_viewscape.gpkg",
  "form_viewscape (conflicted copy, acme_user v99).gpkg",
  "form_exceedance.gpkg",
  "form_exceedance.qml",
  "form_exceedance (conflicted copy, acme_user v99).gpkg",
  "form_exceedance (conflicted copy, acme_user v99).qml",
  "data_field/2023/archive/form_fiss_site_20231106.gpkg",
  "data_field/2023/archive/form_fiss_site_20231106 (conflicted copy, field-user v7).gpkg"
)

test_that("the live conflicted copies are found and parsed", {
  local_mocked_bindings(mm_files = function(project, version = NULL) listing(live_paths))
  cf <- mm_conflicts("acme/river_survey")

  expect_s3_class(cf, "tbl_df")
  expect_equal(nrow(cf), 6L)
  expect_setequal(cf$author, c("acme_user", "field-user"))
  expect_setequal(
    cf$version[cf$base_path == "form_vri_qa.gpkg"], c("v95", "v108")
  )
})

test_that("base_path keeps the extension", {
  # The extension sits on the far side of the parenthetical. Stripping from
  # " (conflicted copy" onwards yields "form_vri_qa", which never matches the
  # "form_vri_qa.gpkg" a caller is about to read -- so the guard built on it
  # would silently never fire. This is the assertion that catches that.
  local_mocked_bindings(mm_files = function(project, version = NULL) listing(live_paths))
  cf <- mm_conflicts("p/q")

  expect_true(all(grepl("[.]", cf$base_path)))
  expect_true("form_vri_qa.gpkg" %in% cf$base_path)
  expect_false("form_vri_qa" %in% cf$base_path)

  # Two copies of one base with different extensions stay distinct.
  exc <- sort(cf$base_path[grepl("^form_exceedance", cf$base_path)])
  expect_identical(exc, c("form_exceedance.gpkg", "form_exceedance.qml"))
})

test_that("matching is on the full path, so an archive conflict is not a root conflict", {
  # Three conflicted form_fiss_site copies live under data_field/2023/archive/
  # in the real project. If matching were on the basename, a stale 2023 archive
  # conflict would abort a harvest of a same-named file at the root.
  local_mocked_bindings(mm_files = function(project, version = NULL) listing(live_paths))
  cf <- mm_conflicts("p/q")

  archive <- cf[grepl("^data_field/", cf$path), ]
  expect_equal(nrow(archive), 1L)
  expect_identical(
    archive$base_path,
    "data_field/2023/archive/form_fiss_site_20231106.gpkg"
  )
  # And nothing at the root was attributed to it.
  expect_false(any(cf$base_path == "form_fiss_site_20231106.gpkg"))
})

test_that("base_present reports whether the project still holds the base", {
  local_mocked_bindings(mm_files = function(project, version = NULL) listing(live_paths))
  cf <- mm_conflicts("p/q")
  expect_true(all(cf$base_present))

  # A conflicted copy whose base was since deleted is a real state and must not
  # error -- it is reported, so a caller can tell it from a resolved conflict.
  local_mocked_bindings(
    mm_files = function(project, version = NULL) {
      listing(setdiff(live_paths, "form_viewscape.gpkg"))
    }
  )
  cf2 <- mm_conflicts("p/q")
  expect_false(cf2$base_present[cf2$base_path == "form_viewscape.gpkg"])
  expect_true(all(cf2$base_present[cf2$base_path != "form_viewscape.gpkg"]))
})

test_that("names that merely contain parentheses are not conflict copies", {
  # The premise of the whole function: a substring match for "conflicted" is
  # what the workflow this replaces used, and these are the files it would
  # wrongly claim. Each is here because it defeats one plausible shortcut.
  decoys <- c(
    "notes (conflicted requirements).md",          # has "conflicted", not the phrase
    "report (draft v2).pdf",                       # has " (... vN)"
    "plan (conflicted copy, bob).gpkg",            # phrase, no version
    "x (conflicted copy, bob v3) extra.gpkg",      # trailing text after the group
    "form_conflicted_copy_notes.gpkg",             # words, no parenthetical
    "form_ok.gpkg"
  )
  local_mocked_bindings(mm_files = function(project, version = NULL) listing(decoys))

  cf <- mm_conflicts("p/q")
  expect_equal(nrow(cf), 0L)
  expect_named(cf, c("path", "base_path", "base_present", "author", "version",
                     "size", "checksum", "mtime"))
})

test_that("a base with no extension still round-trips", {
  local_mocked_bindings(
    mm_files = function(project, version = NULL) {
      listing(c("README", "README (conflicted copy, bob v3)"))
    }
  )
  cf <- mm_conflicts("p/q")
  expect_equal(nrow(cf), 1L)
  expect_identical(cf$base_path, "README")
  expect_true(cf$base_present)
})

test_that("an empty project gives zero rows with the columns present", {
  local_mocked_bindings(mm_files = function(project, version = NULL) listing(character()))
  cf <- mm_conflicts("p/q")
  expect_equal(nrow(cf), 0L)
  expect_named(cf, c("path", "base_path", "base_present", "author", "version",
                     "size", "checksum", "mtime"))
  expect_type(cf$base_present, "logical")
})

test_that("the version actually read is carried through", {
  local_mocked_bindings(mm_files = function(project, version = NULL) listing(live_paths))
  expect_identical(attr(mm_conflicts("p/q"), "version"), "v112")
  expect_identical(
    attr(mm_conflicts("p/q", version = "v112"), "version"), "v112"
  )
})
