test_that("mm_create rejects bad project name", {
  expect_error(mm_create("missing_slash", tempdir()),
               "namespace/project")
})

test_that("mm_create rejects missing path", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  expect_error(mm_create("ns/project", "/nonexistent/path/xyz"),
               "Project directory does not exist")
})

test_that("mm_create refuses when .mergin/ already exists", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  tmp <- tempfile()
  fs::dir_create(fs::path(tmp, ".mergin"))
  on.exit(fs::dir_delete(tmp), add = TRUE)
  expect_error(mm_create("ns/project", tmp),
               "already a Mergin project")
})

test_that("mm_create_check passes when both signals present", {
  tmp <- tempfile()
  fs::dir_create(fs::path(tmp, ".mergin"))
  on.exit(fs::dir_delete(tmp), add = TRUE)
  output <- c("Created project ns/project and pushed content from directory /tmp/x")
  expect_true(mm_create_check(tmp, output, "ns/project"))
})

test_that("mm_create_check raises when success line absent", {
  tmp <- tempfile()
  fs::dir_create(fs::path(tmp, ".mergin"))
  on.exit(fs::dir_delete(tmp), add = TRUE)
  output <- c("Some unexpected CLI output", "no success marker here")
  expect_error(
    mm_create_check(tmp, output, "ns/project"),
    "did not take effect"
  )
})

test_that("mm_create_check raises when .mergin/ scaffold missing", {
  tmp <- tempfile()
  fs::dir_create(tmp)
  on.exit(fs::dir_delete(tmp), add = TRUE)
  output <- c("Created project ns/project and pushed content from directory /tmp/x")
  expect_error(
    mm_create_check(tmp, output, "ns/project"),
    "Local .mergin/ scaffold present: FALSE"
  )
})

test_that("mm_create_check error includes captured CLI output", {
  tmp <- tempfile()
  fs::dir_create(tmp)
  on.exit(fs::dir_delete(tmp), add = TRUE)
  output <- c("HTTP Error 404: NOT FOUND", "namespace not writable")
  expect_error(
    mm_create_check(tmp, output, "ns/project"),
    "HTTP Error 404"
  )
})

test_that("mm_share validates permissions", {
  expect_error(mm_share("ns/project", "user", "admin"),
               "should be one of")
})

test_that("mm_share rejects bad project name", {
  expect_error(mm_share("missing_slash", "user", "writer"),
               "namespace/project")
})

test_that("mm_remove requires confirm = TRUE", {
  expect_error(mm_remove("ns/project"),
               "confirm = TRUE")
})

test_that("mm_remove rejects bad project name", {
  expect_error(mm_remove("missing_slash", confirm = TRUE),
               "namespace/project")
})

test_that("mm_status rejects non-Mergin directory", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  tmp <- tempfile()
  fs::dir_create(tmp)
  on.exit(fs::dir_delete(tmp), add = TRUE)
  expect_error(mm_status(tmp), "Not a Mergin project")
})

test_that("mm_pull rejects non-Mergin directory", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  tmp <- tempfile()
  fs::dir_create(tmp)
  on.exit(fs::dir_delete(tmp), add = TRUE)
  expect_error(mm_pull(tmp), "Not a Mergin project")
})

test_that("mm_push rejects non-Mergin directory", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  tmp <- tempfile()
  fs::dir_create(tmp)
  on.exit(fs::dir_delete(tmp), add = TRUE)
  expect_error(mm_push(tmp), "Not a Mergin project")
})

test_that("mm_check_auth errors when no env vars set", {
  withr::local_envvar(
    MERGIN_USERNAME = "",
    MERGIN_PASSWORD = "",
    MERGIN_AUTH = ""
  )
  expect_error(mm_check_auth(),
               "Mergin authentication not configured")
})

test_that("mm_check_auth passes with username + password", {
  withr::local_envvar(
    MERGIN_USERNAME = "user",
    MERGIN_PASSWORD = "pass",
    MERGIN_AUTH = ""
  )
  expect_true(mm_check_auth())
})

test_that("mm_check_auth passes with token", {
  withr::local_envvar(
    MERGIN_USERNAME = "",
    MERGIN_PASSWORD = "",
    MERGIN_AUTH = "Bearer xyz"
  )
  expect_true(mm_check_auth())
})

test_that("mm_parse_version finds version in push output", {
  push_output <- c(
    "Pushing project ns/project ...",
    "Uploading files: 100%",
    "push finished - new project version v42"
  )
  expect_equal(mm_parse_version(push_output, "/nonexistent.txt"), "v42")
})

test_that("mm_parse_version returns NA when no match", {
  push_output <- c("Pushing...", "Done.")
  expect_true(is.na(mm_parse_version(push_output, "/nonexistent.txt")))
})

test_that("mm_collaborators requires project or namespace", {
  expect_error(mm_collaborators(), "project.*namespace")
})

test_that("mm_collaborators rejects both project and namespace", {
  expect_error(
    mm_collaborators(project = "ns/p", namespace = "ns"),
    "only one of"
  )
})

test_that("mm_collaborators rejects bad project name", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  expect_error(mm_collaborators(project = "missing_slash"),
               "namespace/project")
})

test_that("mm_parse_share parses tab-separated output", {
  out <- c(
    "acme_user2       \twriter              ",
    "Pat Lee - Agency\teditor              ",
    ""
  )
  result <- mm_parse_share(out, "ns/proj")
  expect_equal(nrow(result), 2)
  expect_equal(result$project, c("ns/proj", "ns/proj"))
  expect_equal(result$user, c("acme_user2", "Pat Lee - Agency"))
  expect_equal(result$permissions, c("writer", "editor"))
})

test_that("mm_parse_share handles empty output", {
  result <- mm_parse_share(character(), "ns/proj")
  expect_equal(nrow(result), 0)
  expect_named(result, c("project", "user", "permissions"))
})

test_that("mm_history rejects bad project name", {
  expect_error(mm_history("missing_slash"), "namespace/project")
})

test_that("mm_history rejects bad since type", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  expect_error(mm_history("ns/p", since = 123),
               "NULL, Date, POSIXct, or ISO-8601")
})

test_that("mm_changeset rejects bad project name", {
  expect_error(mm_changeset("missing_slash", "v1"),
               "namespace/project")
})

test_that("mm_changeset rejects bad version format", {
  expect_error(mm_changeset("ns/p", "86"), "must be 'vN'")
  expect_error(mm_changeset("ns/p", "version-1"), "must be 'vN'")
})

test_that("mm_changes_to_tibble flattens added/removed/updated", {
  changes <- list(
    added = list(
      list(path = "a.gpkg", size = 100, checksum = "aaa",
           mtime = "2026-04-01T00:00:00Z")
    ),
    removed = list(),
    updated = list(
      list(path = "b.qgs", size = 200, checksum = "bbb",
           mtime = "2026-04-02T00:00:00Z"),
      list(path = "c.txt", size = 50, checksum = "ccc",
           mtime = "2026-04-02T00:00:01Z")
    )
  )
  result <- mm_changes_to_tibble(changes, "ns/p", "v5")
  expect_equal(nrow(result), 3)
  expect_equal(result$change, c("added", "updated", "updated"))
  expect_equal(result$path, c("a.gpkg", "b.qgs", "c.txt"))
  expect_equal(result$project, rep("ns/p", 3))
  expect_equal(result$version, rep("v5", 3))
})

test_that("mm_changes_to_tibble handles empty changes", {
  changes <- list(added = list(), removed = list(), updated = list())
  result <- mm_changes_to_tibble(changes, "ns/p", "v5")
  expect_equal(nrow(result), 0)
  expect_named(result,
               c("project", "version", "change", "path", "size",
                 "checksum", "mtime"))
})

test_that("mm_diff rejects bad args", {
  expect_error(mm_diff("missing_slash", "a.gpkg", "t", "2025-01-01"),
               "namespace/project")
})

test_that("mm_geodiff_to_tibble flattens insert/update/delete", {
  data <- list(geodiff = list(
    list(type = "insert", table = "t",
         changes = list(
           list(column = 0, new = 7, column_name = "fid"),
           list(column = 1, new = "LSAL", column_name = "code")
         )),
    list(type = "update", table = "t",
         changes = list(
           list(column = 1, old = "XYZ", new = "LSAL",
                column_name = "code")
         )),
    list(type = "delete", table = "t",
         changes = list(
           list(column = 0, old = 99, column_name = "fid")
         )),
    list(type = "insert", table = "other_table",
         changes = list(list(column = 0, new = 1, column_name = "fid")))
  ))
  result <- mm_geodiff_to_tibble(
    data, "ns/p", "v1", "v2", layer = "t"
  )
  expect_equal(nrow(result), 4)  # 2 + 1 + 1; other_table filtered out
  expect_equal(unique(result$table), "t")
  expect_equal(unique(result$change), c("insert", "update", "delete"))
  expect_equal(result$column_name,
               c("fid", "code", "code", "fid"))
  expect_equal(result$row, c(1L, 1L, 2L, 3L))
  expect_equal(unlist(result$new), c(7, "LSAL", "LSAL"))
  expect_equal(unlist(result$old), c("XYZ", 99))
})

test_that("mm_geodiff_to_tibble returns empty tibble on no entries", {
  result <- mm_geodiff_to_tibble(
    list(geodiff = list()), "ns/p", "v1", "v2", "t"
  )
  expect_equal(nrow(result), 0)
  expect_named(result,
               c("project", "from_version", "to_version", "table", "row",
                 "change", "column_name", "old", "new"))
})

test_that("mm_geodiff_to_tibble filters by layer", {
  data <- list(geodiff = list(
    list(type = "insert", table = "target",
         changes = list(list(column = 0, new = 1, column_name = "fid"))),
    list(type = "insert", table = "other",
         changes = list(list(column = 0, new = 2, column_name = "fid")))
  ))
  result <- mm_geodiff_to_tibble(
    data, "ns/p", "v1", "v2", "target"
  )
  expect_equal(nrow(result), 1)
  expect_equal(result$table, "target")
})

test_that("mm_diff end-to-end on tiny local GPKGs (fixture)", {
  skip_if_not_installed("sf")
  # Resolve the same way the package does, so this runs against a uv tool
  # install too - not only a source checkout.
  py <- mm:::.mm_python_bin("python", required = FALSE)
  skip_if(is.null(py), "no python providing mergin/pygeodiff")

  tmp <- tempfile()
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)

  # Build two tiny single-table GPKGs that simulate the watershed_groups
  # scenario: 2 rows kept, 1 row added, 1 row modified.
  pt <- function(x, y) sf::st_sfc(sf::st_point(c(x, y)), crs = 4326)
  base <- sf::st_sf(
    fid  = 1:3,
    code = c("AAA", "BBB", "CCC"),
    name = c("Alpha", "Beta",  "Charlie"),
    geom = c(pt(0, 0), pt(1, 1), pt(2, 2))
  )
  modified <- sf::st_sf(
    fid  = c(1L, 2L, 3L, 4L),
    code = c("AAA", "BBB", "CCC_new", "LSAL"),
    name = c("Alpha", "Beta", "Charlie-v2", "Lower Salmon"),
    geom = c(pt(0, 0), pt(1, 1), pt(2, 2), pt(3, 3))
  )

  old_f <- file.path(tmp, "old.gpkg")
  new_f <- file.path(tmp, "new.gpkg")
  sf::st_write(base,     old_f, layer = "groups", quiet = TRUE)
  sf::st_write(modified, new_f, layer = "groups", quiet = TRUE)

  script <- mm_py_script("mergin_history.py")
  out <- system2(
    py,
    args = c(script, "diff-local",
             "--old-file", shQuote(old_f),
             "--new-file", shQuote(new_f),
             "--layer", "groups"),
    stdout = TRUE, stderr = ""
  )
  data <- jsonlite::fromJSON(paste(out, collapse = ""),
                             simplifyDataFrame = FALSE)
  tbl <- mm_geodiff_to_tibble(
    data, "ns/p", "v1", "v2", "groups"
  )
  # Expect 1 insert (LSAL) and 1 update (CCC → CCC_new + name change)
  by_row <- split(tbl, tbl$row)
  change_types <- vapply(by_row, function(x) x$change[1], character(1))
  expect_true("insert" %in% change_types)
  expect_true("update" %in% change_types)
  # The insert row should include "LSAL" somewhere
  insert_vals <- unlist(tbl$new[tbl$change == "insert"])
  expect_true(any(grepl("LSAL", insert_vals, fixed = TRUE)))
})

test_that("mm_healthcheck returns logical and flags missing auth", {
  withr::local_envvar(
    MERGIN_USERNAME = "", MERGIN_PASSWORD = "", MERGIN_AUTH = ""
  )
  res <- suppressMessages(mm_healthcheck(server = FALSE))
  expect_false(res)
})

test_that("mm_healthcheck rejects non-flag server arg", {
  expect_error(mm_healthcheck(server = "yes"))
})

test_that("mm_as_posix accepts NULL, Date, POSIXct, and ISO string", {
  expect_null(mm_as_posix(NULL, "since"))
  expect_s3_class(mm_as_posix(Sys.Date(), "since"), "POSIXct")
  expect_s3_class(mm_as_posix(Sys.time(), "since"), "POSIXct")
  expect_s3_class(mm_as_posix("2026-04-01", "since"), "POSIXct")
})

test_that("mm_parse_version falls back to log file when stdout is sparse", {
  log_path <- tempfile()
  writeLines(c(
    "2026-04-09 13:19:18,064 will upload 6 items",
    "2026-04-09 13:19:22,408 Finishing transaction",
    "2026-04-09 13:19:27,974 --- push finished - new project version v77"
  ), log_path)
  on.exit(unlink(log_path), add = TRUE)
  expect_equal(mm_parse_version(c("", "Done"), log_path), "v77")
})

test_that("mm_parse_version skips the log fallback when log_path is NULL", {
  expect_equal(mm_parse_version("push finished - new project version v9", NULL), "v9")
  expect_true(is.na(mm_parse_version(c("", "Done"), NULL)))
})

# mm_project_name / local_version ----------------------------------

write_mergin_json <- function(json, env = parent.frame()) {
  dir <- withr::local_tempdir("mmmergin_", .local_envir = env)
  fs::dir_create(fs::path(dir, ".mergin"))
  writeLines(json, fs::path(dir, ".mergin", "mergin.json"))
  dir
}

test_that("mm_project_name handles the new combined-name format", {
  dir <- write_mergin_json(
    '{"name": "acme/ng_koot_west_2023", "version": "v42"}'
  )
  expect_equal(mm_project_name(dir), "acme/ng_koot_west_2023")
})

test_that("mm_project_name handles the old namespace-key format", {
  dir <- write_mergin_json(
    '{"name": "moti_jerv_2023", "namespace": "acme", "version": "v7"}'
  )
  expect_equal(mm_project_name(dir), "acme/moti_jerv_2023")
})

test_that("mm_project_name errors without mergin.json", {
  dir <- withr::local_tempdir()
  expect_error(mm_project_name(dir), "Not a Mergin project")
})

test_that("mm_project_name errors when namespace is unresolvable", {
  dir <- write_mergin_json('{"name": "bare_name", "version": "v7"}')
  expect_error(mm_project_name(dir), "namespace")
})

test_that("mm_local_version reads the synced version", {
  dir <- write_mergin_json('{"name": "ns/proj", "version": "v194"}')
  expect_equal(mm_local_version(dir), "v194")
})

test_that("mm_local_version returns NA when metadata is absent", {
  dir <- withr::local_tempdir()
  expect_true(is.na(mm_local_version(dir)))
})

test_that("mm_version_num extracts the numeric part", {
  expect_equal(mm_version_num("v194"), 194L)
  expect_true(is.na(mm_version_num("vNA")))
  expect_true(is.na(mm_version_num(NA_character_)))
})

# mm_push_verify ------------------------------------------
# End-to-end cases are in test-mm_sync.R; these pin single branches.

fake_server <- function(nums, authors = rep("me", length(nums))) {
  v <- paste0("v", nums)
  list(versions = data.frame(version = v, num = nums, author = authors,
                             stringsAsFactors = FALSE),
       num = max(nums), version = paste0("v", max(nums)))
}
pending_n <- function(paths = character(), user = "me",
                      checksums = stats::setNames(character(0), character(0))) {
  list(user = user, role = "writer",
       filtered = list(added = paths, updated = character(),
                       removed = character(), total = length(paths)),
       checksums = checksums)
}
vfiles <- function(paths, checksum = NA_character_) {
  data.frame(path = paths, checksum = checksum, stringsAsFactors = FALSE)
}

test_that("push_verify trusts the post-push local metadata bump", {
  # The CLI bumps .mergin/mergin.json only when its own push lands - no
  # server roundtrip needed.
  local_mocked_bindings(
    mm_local_version = function(path) "v195",
    mm_project_name = function(path) stop("server must not be queried"),
    mm_server_state = function(...) stop("server must not be queried")
  )
  expect_equal(
    mm_push_verify("some/path", "v194", "Done", pending_n("a")),
    "v195"
  )
})

test_that("push_verify names our own version when local metadata stayed behind", {
  local_mocked_bindings(
    mm_local_version = function(path) "v16",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) fake_server(16:17),
    mm_version_files = function(project, version) {
      vfiles(c("a.gpkg", "b.jpg"), c(NA, "cb"))
    }
  )
  expect_error(
    mm_push_verify("p", "v16", "Done",
                           pending_n(c("a.gpkg", "b.jpg", "c.jpg"),
                                     checksums = c(b.jpg = "cb", c.jpg = "cc"))),
    "landed on the server as v17.*mm_download"
  )
})

test_that("a same-login version whose whole file differs is not ours", {
  local_mocked_bindings(
    mm_local_version = function(path) "v16",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) fake_server(16:17),
    mm_version_files = function(project, version) {
      vfiles("b.jpg", "from_the_phone")
    }
  )
  expect_error(
    mm_push_verify("p", "v16", "Done",
                           pending_n("b.jpg", checksums = c(b.jpg = "cb"))),
    "did NOT land"
  )
})

test_that("a GeoPackage-only match says a checksum could not confirm it", {
  local_mocked_bindings(
    mm_local_version = function(path) "v16",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) fake_server(16:17),
    mm_version_files = function(project, version) vfiles("a.gpkg")
  )
  expect_error(
    mm_push_verify("p", "v16", "Done", pending_n("a.gpkg")),
    "landed on the server as v17.*no checksum confirms it"
  )
})

test_that("a match only a removal or a checksum-less file supports carries the caveat", {
  for (vf in list(vfiles("notes.txt"), vfiles("b.jpg", NA_character_))) {
    local_mocked_bindings(
      mm_local_version = function(path) "v16",
      mm_project_name = function(path) "ns/proj",
      mm_server_state = function(project, since) fake_server(16:17),
      mm_version_files = function(project, version) vf
    )
    pend <- pending_n(c("b.jpg"), checksums = c(b.jpg = "cb"))
    pend$filtered$removed <- "notes.txt"
    expect_error(mm_push_verify("p", "v16", "Done", pend),
                 "landed on the server as v17.*no checksum confirms it",
                 info = vf$path)
  }
})

test_that("a project at v0 asks the server from version 1", {
  seen <- NULL
  local_mocked_bindings(
    mm_local_version = function(path) "v0",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) {
      seen <<- since
      fake_server(1)
    },
    mm_version_files = function(project, version) vfiles("x.txt")
  )
  expect_error(mm_push_verify("p", "v0", "Done", pending_n("a")))
  expect_equal(seen, 1L)
})

test_that("a non-zero exit counts as a failure line", {
  local_mocked_bindings(mm_local_version = function(path) "v17")
  expect_error(
    mm_push_verify("p", "v16", "Done", pending_n("a"), failed = TRUE),
    "client reported a failure after it"
  )
})

test_that("a bumped local version with a failure line is an error", {
  local_mocked_bindings(mm_local_version = function(path) "v17")
  expect_error(
    mm_push_verify("p", "v16",
                           c("Error: Detail: Failed to apply push changes"),
                           pending_n("a")),
    "client reported a failure after it"
  )
})

test_that("push_verify does not claim a version that changed a path we did not have", {
  local_mocked_bindings(
    mm_local_version = function(path) "v16",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) fake_server(16:17),
    mm_version_files = function(project, version) {
      vfiles(c("a.gpkg", "z.jpg"))
    }
  )
  expect_error(
    mm_push_verify("p", "v16", "Done", pending_n("a.gpkg")),
    "did NOT land.*another machine"
  )
})

test_that("push_verify does not claim a version by another author", {
  local_mocked_bindings(
    mm_local_version = function(path) "v194",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) {
      fake_server(194:195, c("me", "phone"))
    },
    mm_version_files = function(...) stop("only our versions are read")
  )
  expect_error(
    mm_push_verify("p", "v194", "Done", pending_n("a")),
    "did NOT land"
  )
})

test_that("push_verify errors when server unchanged and output shows failure", {
  local_mocked_bindings(
    mm_local_version = function(path) "v194",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) fake_server(194)
  )
  expect_error(
    mm_push_verify(
      "some/path", "v194",
      c("Done", "Push failed with HTTP code 504. Upload details: 106 chunks"),
      pending_n()
    ),
    "did NOT create a new version"
  )
})

test_that("the client's own failure strings count as failure, with nothing pending", {
  # With nothing pending, only the failure line separates a no-op from a
  # failed push. These are the strings mergin-client 0.14.2 writes; the
  # earlier pattern (`push failed|HTTP code`) matched none of the first three.
  local_mocked_bindings(
    mm_local_version = function(path) "v194",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) fake_server(194)
  )
  for (line in c("Error: Detail: Project not found\nHTTP Error: 404",
                 "2026-08-23 INFO --- push finish failed!",
                 "HTTP Error 404: NOT FOUND",
                 "Invalid project directory (x)",
                 "Unhandled exception!")) {
    expect_error(
      mm_push_verify("p", "v194", c("Done", line), pending_n()),
      "did NOT create a new version", info = line
    )
  }
})

test_that("push_verify treats unchanged server, nothing pending, no failure as a no-op", {
  local_mocked_bindings(
    mm_local_version = function(path) "v194",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) fake_server(194)
  )
  expect_equal(
    suppressMessages(
      mm_push_verify("some/path", "v194", "Already up to date",
                             pending_n())
    ),
    "v194"
  )
})

test_that("push_verify with changes pending and an unmoved server is an error", {
  local_mocked_bindings(
    mm_local_version = function(path) "v194",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(project, since) fake_server(194)
  )
  expect_error(
    mm_push_verify("p", "v194", "Done", pending_n("a")),
    "did NOT create a new version"
  )
})

test_that("push_verify errors when the server cannot be queried, marker or not", {
  local_mocked_bindings(
    mm_local_version = function(path) "v194",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(...) stop("connection refused")
  )
  for (out in list("Done", "Push failed with HTTP code 504")) {
    expect_error(
      mm_push_verify("p", "v194", out, pending_n("a")),
      "could not be verified against the server.*connection refused"
    )
  }
})

test_that("push_verify gives a removed project its own message", {
  local_mocked_bindings(
    mm_local_version = function(path) "v194",
    mm_project_name = function(path) "ns/proj",
    mm_server_state = function(...) {
      stop("mergin_history.py versions failed (exit 1)\nstderr:\nHTTP Error: 404")
    }
  )
  expect_error(
    mm_push_verify("p", "v194", "Done", pending_n("a")),
    "not found on the server \\(HTTP 404\\)"
  )
})

test_that("push_verify errors when the pre-push version is unknown", {
  local_mocked_bindings(
    mm_local_version = function(path) NA_character_
  )
  expect_error(
    mm_push_verify("some/path", NA_character_, "Done", pending_n()),
    "local version before the push is unknown"
  )
})

test_that("mm_project_name handles the workspace-object format", {
  dir <- write_mergin_json(paste0(
    '{"name": "test_kotl_20260505", ',
    '"workspace": {"id": 1234, "name": "acme"}, "version": "v5"}'
  ))
  expect_equal(mm_project_name(dir), "acme/test_kotl_20260505")
})

# Binary resolution ---------------------------------------------------

test_that("mm_bin/py_bin delegate to the shared resolver", {
  local_mocked_bindings(
    .mm_python_bin = function(name, required = TRUE) paste0("/fake/", name)
  )
  expect_equal(mm_bin(), "/fake/mergin")
  expect_equal(mm_py_bin(), "/fake/python")
})

test_that("a missing mergin CLI names a command that exists", {
  local_no_venvs()
  # The old message said `uv sync --project inst/python` - a path that is not
  # present in an installed package, where inst/ is flattened away.
  err <- expect_error(mm_bin())
  msg <- conditionMessage(err)
  expect_match(msg, "uv tool install mergin-client", fixed = TRUE)
  expect_false(grepl("inst/python", msg, fixed = TRUE))
})

test_that("mm_resolve_version reports a failed python call", {
  # Without an exit-code check this reaches jsonlite as "" and reports
  # `lexical error: invalid char in json text`, naming neither the script
  # nor the project.
  local_mocked_bindings(mm_py_bin = function() "/usr/bin/false")
  expect_error(
    mm_resolve_version("acme/whatever", when = NULL),
    "mergin_history.py versions for acme/whatever failed"
  )
})

test_that("mm_py_script points at the shipped script", {
  # `scripts/` is NOT .Rbuildignore'd, so unlike the binaries it needs no
  # fallback chain - but a missing one must not suggest building a venv.
  expect_true(file.exists(mm_py_script("mergin_history.py")))
  err <- expect_error(mm_py_script("no_such_script.py"))
  expect_false(grepl("uv sync", conditionMessage(err), fixed = TRUE))
})
