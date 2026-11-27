# Inspecting and fetching from Mergin without cloning.
#
# Nothing here touches the network. `mm_py_json()` is the single seam
# every one of these functions goes through, so mocking it exercises the parsing
# and the guards against JSON shaped exactly as the server sends it - captured
# live from `acme` rather than invented.

# ---- workspaces and the default ---------------------------------------------

live_workspaces <- list(
  list(id = 2, name = "guest_a", role = "guest"),
  list(id = 3, name = "guest_b", role = "guest"),
  list(id = 1234, name = "acme", role = "owner")
)

test_that("workspaces come back as a tibble", {
  local_mocked_bindings(
    mm_py_json = function(args, what) live_workspaces
  )
  ws <- mm_workspaces()
  expect_s3_class(ws, "tbl_df")
  expect_equal(ws$name, c("guest_a", "guest_b", "acme"))
  expect_equal(ws$id, c(2L, 3L, 1234L))
  expect_type(ws$id, "integer")
})

test_that("the default workspace is the one this account owns", {
  # It cannot be guessed: the server answers a wrong namespace with HTTP 404
  # and nothing to go on, and a GitHub org name is not a Mergin namespace.
  local_mocked_bindings(
    mm_py_json = function(args, what) live_workspaces
  )
  expect_equal(mm_workspace_default(), "acme")
})

test_that("no owned workspace errors, and says what is visible", {
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      Filter(function(w) w$role != "owner", live_workspaces)
    }
  )
  expect_error(mm_workspace_default(), "No workspace is owned")
  expect_error(mm_workspace_default(), "guest_a \\(guest\\)")
})

test_that("several owned workspaces errors rather than picking one", {
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      list(list(id = 1, name = "a", role = "owner"),
           list(id = 2, name = "b", role = "owner"))
    }
  )
  expect_error(mm_workspace_default(), "Several owned")
  expect_error(mm_workspace_default(), "a, b")
})

test_that("an account with no workspaces returns an empty tibble, not an error", {
  local_mocked_bindings(mm_py_json = function(args, what) list())
  ws <- mm_workspaces()
  expect_s3_class(ws, "tbl_df")
  expect_equal(nrow(ws), 0L)
})

# ---- the project list --------------------------------------------------------

live_projects <- list(
  list(name = "demo", namespace = "acme", version = "v13",
       disk_usage = 327132818, updated = "2026-08-16T14:53:13Z",
       permissions = list(delete = TRUE, update = TRUE, upload = TRUE),
       has_conflict = FALSE, id = "x1"),
  list(name = "river_survey", namespace = "acme",
       version = "v111", disk_usage = 2750000000,
       updated = "2026-07-27T23:36:39Z",
       permissions = list(delete = FALSE, update = TRUE, upload = TRUE),
       has_conflict = TRUE, id = "x2")
)

test_that("projects come back with the fields a caller decides on", {
  local_mocked_bindings(
    mm_py_json = function(args, what) live_projects
  )
  p <- suppressMessages(mm_list("acme"))
  expect_equal(p$project,
               c("acme/demo", "acme/river_survey"))
  expect_equal(p$version, c("v13", "v111"))
  expect_equal(p$has_conflict, c(FALSE, TRUE))
  expect_equal(format(p$updated[[1]], "%Y-%m-%d %H:%M:%S", tz = "UTC"),
               "2026-08-16 14:53:13")
})

test_that("size is bytes, because that is what a fetch decision needs", {
  local_mocked_bindings(
    mm_py_json = function(args, what) live_projects
  )
  p <- suppressMessages(mm_list("acme"))
  expect_type(p$size, "double")
  expect_equal(p$size[[1]], 327132818)
})

test_that("permissions keeps the names granted, not the booleans", {
  # `permissions` is `{delete, update, upload}` booleans, not a role string.
  # Pasting the values gives "TRUE,TRUE,TRUE", which is what the first draft
  # did and what reading a real listing caught.
  local_mocked_bindings(
    mm_py_json = function(args, what) live_projects
  )
  p <- suppressMessages(mm_list("acme"))
  expect_equal(p$permissions, c("delete,update,upload", "update,upload"))
})

test_that("an empty workspace returns the same columns as a full one", {
  local_mocked_bindings(mm_py_json = function(args, what) list())
  empty <- suppressMessages(mm_list("acme"))
  local_mocked_bindings(
    mm_py_json = function(args, what) live_projects
  )
  full <- suppressMessages(mm_list("acme"))
  expect_equal(nrow(empty), 0L)
  expect_equal(names(empty), names(full))
})

test_that("mm_list defaults its workspace", {
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      if (identical(args[[1]], "workspaces")) live_workspaces else live_projects
    }
  )
  expect_equal(nrow(suppressMessages(mm_list())), 2L)
})

# ---- the file list -----------------------------------------------------------

live_files <- list(
  version = "v13",
  files = list(
    list(path = "demo.qgs", size = 2244889,
         checksum = "40cc85f527b85a804e0f26d2cc0249234b208de1",
         mtime = "2026-08-16T14:53:13Z"),
    list(path = "form_crossings.gpkg", size = 122880,
         checksum = "aaaa", mtime = "2026-08-16T14:53:13Z")
  )
)

test_that("files list with the version actually read attached", {
  # `version = NULL` resolves server-side, so the caller cannot know which
  # version they got unless it comes back.
  local_mocked_bindings(mm_py_json = function(args, what) live_files)
  f <- mm_files("acme/demo")
  expect_equal(f$path, c("demo.qgs", "form_crossings.gpkg"))
  expect_equal(attr(f, "version"), "v13")
  expect_equal(f$size[[1]], 2244889)
})

test_that("a project with no files is not an error", {
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      list(version = "v1", files = list())
    }
  )
  f <- mm_files("ns/p")
  expect_equal(nrow(f), 0L)
  expect_equal(attr(f, "version"), "v1")
})

test_that("the requested version is forwarded to the helper", {
  # Nothing asserted this, so `--version` could have stopped being appended and
  # every pinned read would have silently become a HEAD read - which is the
  # shape of the version-listing bug itself, arriving from the R side instead of the Python one.
  seen <- NULL
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      seen <<- args
      live_files
    }
  )
  mm_files("ns/p", "v10")
  expect_true(all(c("--version", "v10") %in% seen))
  expect_equal(seen[[which(seen == "--version") + 1L]], "v10")

  seen <- NULL
  mm_files("ns/p")
  expect_false("--version" %in% seen)
})

test_that("a version that is not 'vN' is refused before the server is asked", {
  # The load-bearing half is that the server is never reached. A round trip that
  # happens to fail server-side is not the same guard: `""` is falsy, so the
  # mergin client never sends it and HEAD comes back looking like a valid answer.
  #
  # BOTH seams have to be blocked. `mm_changeset()` and
  # `mm_download_file()` do not go through `mm_py_json()` - they
  # call `system2()` themselves - so mocking that alone leaves 2 of the 5 entry
  # points free to shell out to the real server on a machine with credentials in
  # the environment. `mm_py_bin()` is the seam they share.
  local_mocked_bindings(
    mm_py_json = function(args, what) stop("must not reach the server"),
    mm_py_bin = function() stop("must not reach the server")
  )
  entry <- list(
    files     = function(v) mm_files("ns/p", v),
    conflicts = function(v) mm_conflicts("ns/p", v),
    file_get  = function(v) mm_file_get("ns/p", "a", tempfile(), v),
    changeset = function(v) mm_changeset("ns/p", v),
    download  = function(v) mm_download_file("ns/p", "a", v, tempfile())
  )
  for (nm in names(entry)) {
    for (bad in c("", "18", "V18", "banana", "v18 ", "v-1")) {
      expect_error(entry[[nm]](bad), "must be 'vN'",
                   info = paste(nm, encodeString(bad, quote = '"')))
    }
    # `NA` is what a blank cell in a pin list becomes once readr has typed the
    # column, so it is the realistic sibling of `""` rather than an exotic one.
    # `chk_string()` catches it first, hence a different message - what matters
    # is that it is refused before the server is asked, not which guard did it.
    expect_error(entry[[nm]](NA_character_), "non-missing", info = nm)
  }
})

test_that("NULL means HEAD everywhere it is allowed, and is refused where it is not", {
  local_mocked_bindings(mm_py_json = function(args, what) live_files)
  expect_no_error(mm_files("ns/p", NULL))
  expect_no_error(mm_conflicts("ns/p", NULL))
  # `changeset` and `download_file` name one version by definition - there is no
  # HEAD to fall back to, so NULL is a caller error rather than a default.
  expect_error(mm_changeset("ns/p", NULL), "got NULL")
  expect_error(mm_download_file("ns/p", "a", NULL, tempfile()), "got NULL")
})

test_that("v0 is accepted and answers with nothing, rather than being refused", {
  # Valid shape, and the server really does report `v0` with an empty listing
  # (measured 2026-09-05). Nothing is invented, so it is not the class the guard
  # exists for - and `mm_changeset()` has always admitted it.
  local_mocked_bindings(
    mm_py_json = function(args, what) list(version = "v0", files = list())
  )
  f <- mm_files("ns/p", "v0")
  expect_equal(nrow(f), 0L)
  expect_equal(attr(f, "version"), "v0")
})

test_that("a project name without a namespace is refused", {
  for (fn in list(mm_files,
                  function(p) mm_file_get(p, "a", "b"))) {
    expect_error(fn("demo"), "namespace/project")
  }
})

# ---- fetching ----------------------------------------------------------------

test_that("a fetch lands the file and reports the resolved version", {
  dir <- withr::local_tempdir()
  out <- fs::path(dir, "got.qgs")
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      list(version = "v13",
           files = list(list(path = "a.qgs", size = 7, checksum = NA,
                             mtime = "2026-01-01T00:00:00Z")))
    },
    mm_download_file = function(project, path, version, dest) {
      expect_equal(version, "v13")
      writeLines("hello", dest)
      invisible(dest)
    }
  )
  expect_message(mm_file_get("ns/p", "a.qgs", out), "Fetched")
  expect_true(fs::file_exists(out))
})

test_that("a truncated download is caught by its checksum, and removed", {
  # The download reads in chunks and treats a short read as end-of-file, so a
  # truncated transfer writes a plausible file. Asserting the file merely exists
  # would pass. The listing already carries the checksum, so this is free.
  dir <- withr::local_tempdir()
  out <- fs::path(dir, "got.qgs")
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      list(version = "v13",
           files = list(list(path = "a.qgs", size = 7,
                             checksum = "not_the_real_one",
                             mtime = "2026-01-01T00:00:00Z")))
    },
    mm_download_file = function(project, path, version, dest) {
      writeLines("truncated", dest)
      invisible(dest)
    }
  )
  expect_error(mm_file_get("ns/p", "a.qgs", out), "Checksum mismatch")
  expect_false(fs::file_exists(out))
})

test_that("a checksum that matches passes", {
  dir <- withr::local_tempdir()
  out <- fs::path(dir, "got.qgs")
  scratch <- fs::path(dir, "scratch")
  writeLines("hello", scratch)
  real <- digest::digest(file = scratch, algo = "sha1")
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      list(version = "v13",
           files = list(list(path = "a.qgs", size = 6, checksum = real,
                             mtime = "2026-01-01T00:00:00Z")))
    },
    mm_download_file = function(project, path, version, dest) {
      writeLines("hello", dest)
      invisible(dest)
    }
  )
  expect_message(mm_file_get("ns/p", "a.qgs", out), "Fetched")
  expect_equal(digest::digest(file = out, algo = "sha1"), real)
})

test_that("an existing destination is not overwritten unless asked", {
  # A fetched .qgs landing on a live project file is the expensive mistake here.
  dir <- withr::local_tempdir()
  out <- fs::path(dir, "got.qgs")
  writeLines("do not clobber me", out)
  local_mocked_bindings(
    mm_py_json = function(args, what) stop("must not reach the server"),
    mm_download_file = function(...) stop("must not download")
  )
  expect_error(mm_file_get("ns/p", "a.qgs", out), "already exists")
  expect_equal(readLines(out), "do not clobber me")
})

test_that("a path that is not in the project fails before downloading", {
  dir <- withr::local_tempdir()
  local_mocked_bindings(
    mm_py_json = function(args, what) live_files,
    mm_download_file = function(...) stop("must not download")
  )
  expect_error(
    mm_file_get("ns/p", "nope.qgs", fs::path(dir, "x")),
    "File not in ns/p at v13"
  )
})

# ---- the seam ----------------------------------------------------------------

test_that("exit 0 with unusable output is an error, not an empty result", {
  # The mergin CLI exits 0 in some failure modes, and this subsystem does
  # not trust an exit code anywhere. A helper that returns nothing parseable
  # must not read as "the workspace is empty".
  local_mocked_bindings(
    mm_check_auth = function() invisible(TRUE),
    mm_py_bin = function() "/bin/echo",
    mm_py_script = function(name) "ignored"
  )
  expect_error(mm_py_json("workspaces", "the workspace list"),
               "no usable JSON")
})

# ---- workspace usage ---------------------------------------------------------

usage_record <- list(storage = list(quota = 53687091200, usage = 10905638736),
                     editors = list(quota = 5, editors_count = 2))

test_that("workspace usage resolves the name to its id and keeps storage", {
  asked <- NULL
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      if (identical(args[[1]], "workspaces")) return(live_workspaces)
      asked <<- args
      usage_record
    }
  )
  u <- mm_workspace_usage()
  expect_equal(asked, c("workspace-usage", "--id", "1234"))
  expect_equal(u, tibble::tibble(workspace = "acme",
                                 storage_usage = 10905638736,
                                 storage_quota = 53687091200))
})

test_that("a workspace this account cannot see is refused by name", {
  local_mocked_bindings(
    mm_py_json = function(args, what) live_workspaces
  )
  expect_error(mm_workspace_usage("elsewhere"),
               "not visible to this account: elsewhere")
})

test_that("a usage record without storage is an error, not a zero", {
  local_mocked_bindings(
    mm_py_json = function(args, what) {
      if (identical(args[[1]], "workspaces")) live_workspaces else
        list(editors = list(quota = 5))
    }
  )
  expect_error(mm_workspace_usage("acme"), "carries no storage")
})
