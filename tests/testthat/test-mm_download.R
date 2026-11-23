# mm_download() ---------------------------------------------
#
# The mergin CLI exits 0 on every download failure (cli.py catches ClientError
# and everything else, and returns early with no auth), so the verdict is read
# off disk. These tests drive the real system2() call through a fake `mergin`
# script rather than mocking the call away.

fake_listing <- function(paths, sizes, version) {
  out <- tibble::tibble(
    path = paths,
    size = as.numeric(sizes),
    checksum = NA_character_,
    mtime = as.POSIXct(NA_character_, tz = "UTC")
  )
  attr(out, "version") <- version
  out
}

# A directory shaped like a finished download: files on disk, and
# .mergin/mergin.json carrying the version and the server's listing.
# `listed` is the listing's sizes, defaulting to what is on disk.
write_download <- function(dir, files, version, listed = files,
                           project = "ns/proj") {
  fs::dir_create(fs::path(dir, ".mergin"))
  for (f in names(files)) {
    fs::dir_create(fs::path_dir(fs::path(dir, f)))
    writeBin(as.raw(rep(65L, files[[f]])), fs::path(dir, f))
  }
  meta <- list(
    name = project, version = version,
    files = lapply(names(listed), function(f) {
      list(path = f, size = listed[[f]], version = version)
    })
  )
  jsonlite::write_json(meta, fs::path(dir, ".mergin", "mergin.json"),
                       auto_unbox = TRUE)
  dir
}

no_server <- function(...) stop("server must not be queried")

test_that("mm_download refuses bad arguments before auth", {
  # No auth set: reaching auth would raise a different error, so each refusal
  # is proven to come first.
  withr::local_envvar(MERGIN_USERNAME = "", MERGIN_PASSWORD = "",
                      MERGIN_AUTH = "")
  local_mocked_bindings(mm_files = no_server)

  expect_error(mm_download("missing_slash", tempfile()),
               "namespace/project")
  # '' would otherwise resolve to the working directory.
  expect_error(mm_download("ns/proj", ""), "must not be empty")

  full <- withr::local_tempdir()
  writeLines("x", fs::path(full, "a.txt"))
  expect_error(mm_download("ns/proj", full), "already exists")

  # The CLI refuses an EMPTY directory too, and exits 0 when it does.
  empty <- withr::local_tempdir()
  expect_error(mm_download("ns/proj", empty), "already exists")

  # A dangling symlink passes os.path.exists() in the CLI as well.
  link <- fs::path(withr::local_tempdir(), "link")
  fs::link_create(fs::path(tempdir(), "no_such_target_xyz"), link)
  expect_error(mm_download("ns/proj", link), "already exists")
})

test_that("mm_download refuses a malformed version before auth", {
  withr::local_envvar(MERGIN_USERNAME = "", MERGIN_PASSWORD = "",
                      MERGIN_AUTH = "")
  local_mocked_bindings(mm_files = no_server)
  target <- fs::path(withr::local_tempdir(), "proj")
  # "" is the shape a blank pin cell takes, and the client reads it as HEAD.
  for (v in list("", "10", "v1.2", NA_character_)) {
    expect_error(mm_download("ns/proj", target, version = v),
                 "version")
  }
  expect_false(fs::dir_exists(target))
})

test_that("mm_download refuses a server version it cannot pin", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  target <- fs::path(withr::local_tempdir(), "proj")
  testthat::local_mocked_bindings(
    mm_bin = function() "/bin/false",
    mm_files = function(project, version = NULL) {
      fake_listing("a.qgs", 3, "")
    }
  )
  expect_error(mm_download("ns/proj", target), "no usable version")
  expect_false(fs::dir_exists(target))
})

test_that("download_check passes on a complete download", {
  dir <- write_download(withr::local_tempfile(),
                        c("a.qgs" = 10, "d/b.gpkg" = 3), "v5")
  local_mocked_bindings(mm_files = no_server)
  expect_equal(mm_download_check(dir, "Done", "ns/proj", "v5"), "v5")
})

test_that("download_check raises when mergin.json was never written", {
  # .mergin/ is created at the start of a download; mergin.json at the end.
  dir <- withr::local_tempfile()
  fs::dir_create(fs::path(dir, ".mergin"))
  writeLines("log", fs::path(dir, ".mergin", "client-log.txt"))
  expect_error(
    mm_download_check(dir, "Error: boom", "ns/proj", "v5"),
    "did not complete.*Error: boom"
  )
})

test_that("download_check raises when the copy is not the pinned version", {
  dir <- write_download(withr::local_tempfile(), c("a.qgs" = 10), "v4")
  expect_error(mm_download_check(dir, "Done", "ns/proj", "v5"),
               "v4.*pinned to v5")
})

test_that("download_check raises when mergin.json carries no file list", {
  dir <- withr::local_tempfile()
  fs::dir_create(fs::path(dir, ".mergin"))
  writeLines('{"name": "ns/proj", "version": "v5"}',
             fs::path(dir, ".mergin", "mergin.json"))
  expect_error(mm_download_check(dir, "Done", "ns/proj", "v5"),
               "could not read the file list")
})

test_that("download_check names a missing file and a size mismatch", {
  local_mocked_bindings(mm_files = no_server)

  dir <- write_download(withr::local_tempfile(), c("a.qgs" = 10), "v5",
                        listed = c("a.qgs" = 10, "gone.tif" = 9))
  expect_error(mm_download_check(dir, "Done", "ns/proj", "v5"),
               "Missing.*gone.tif")

  dir <- write_download(withr::local_tempfile(), c("b.tif" = 2), "v5",
                        listed = c("b.tif" = 5))
  expect_error(mm_download_check(dir, "Done", "ns/proj", "v5"),
               "b.tif: 2 bytes on disk, 5 listed")
})

test_that("download_check does not size-check a .gpkg or .sqlite", {
  # Upstream skips these when the version is no longer the latest, because the
  # server may rebuild an older one on demand; a mismatch is not evidence.
  dir <- write_download(withr::local_tempfile(),
                        c("f.gpkg" = 2, "g.SQLITE" = 2), "v5",
                        listed = c("f.gpkg" = 7, "g.SQLITE" = 7))
  expect_equal(mm_download_check(dir, "Done", "ns/proj", "v5"), "v5")
})

# End to end through a fake CLI ---------------------------------------------
#
# The CLI is called as: download <project> <staging> --version <vN>, so $2 is
# the project, $3 the staging directory and $5 the pinned version. Staging is
# <reserve>/<basename>, and <reserve> sits beside the target, so the target's
# parent is $(dirname "$(dirname "$3")").

fake_cli <- function(body) {
  bin <- withr::local_tempfile(.local_envir = parent.frame(), fileext = ".sh")
  writeLines(c("#!/bin/sh", body), bin)
  Sys.chmod(bin, "0755")
  bin
}

# Writes a complete copy at whatever version the CLI was pinned to, so a
# missing --version leaves mergin.json without one.
complete_copy <- c(
  'mkdir -p "$3/.mergin"',
  'printf "abc" > "$3/a.qgs"',
  paste0('printf \'{"name": "%s", "version": "%s", "files": ',
         '[{"path": "a.qgs", "size": 3}]}\' "$2" "$5" ',
         '> "$3/.mergin/mergin.json"')
)

mock_cli <- function(bin, env = parent.frame()) {
  testthat::local_mocked_bindings(
    mm_bin = function() bin,
    mm_files = function(project, version = NULL) {
      fake_listing("a.qgs", 3, "v5")
    },
    .env = env
  )
}

# Only `target` itself may remain in its parent: no staging directory left.
expect_no_staging <- function(parent, target = NULL) {
  left <- as.character(fs::path_file(fs::dir_ls(parent, all = TRUE)))
  want <- if (is.null(target)) character() else fs::path_file(target)
  testthat::expect_setequal(left, as.character(want))
}

test_that("mm_download returns the path after a verified download", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  mock_cli(fake_cli(c(complete_copy, "echo Done")))
  # A space in the path must survive shQuote().
  parent <- withr::local_tempdir()
  target <- fs::path(parent, "with space")
  res <- mm_download("ns/proj", target)
  expect_equal(as.character(res), as.character(target))
  expect_equal(mm_local_version(target), "v5")
  expect_no_staging(parent, target)
})

test_that("a requested version is listed, pinned and checked", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  asked <- "not called"
  bin <- fake_cli(c(complete_copy, "echo Done"))
  testthat::local_mocked_bindings(
    mm_bin = function() bin,
    mm_files = function(project, version = NULL) {
      asked <<- version
      # The server normalises zero padding; the pin uses its spelling.
      fake_listing("a.qgs", 3, "v10")
    }
  )
  parent <- withr::local_tempdir()
  target <- fs::path(parent, "proj")
  mm_download("ns/proj", target, version = "v010")
  expect_equal(asked, "v010")
  # complete_copy writes the version it was pinned to via --version.
  expect_equal(mm_local_version(target), "v10")
  expect_no_staging(parent, target)
})

test_that("HEAD is asked for when no version is given", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  asked <- "not called"
  bin <- fake_cli(c(complete_copy, "echo Done"))
  testthat::local_mocked_bindings(
    mm_bin = function() bin,
    mm_files = function(project, version = NULL) {
      asked <<- version
      fake_listing("a.qgs", 3, "v5")
    }
  )
  mm_download("ns/proj", fs::path(withr::local_tempdir(), "proj"))
  expect_null(asked)
})

test_that("a download that fails with exit 0 is refused and cleaned up", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  # The CLI's shape on failure: directory and .mergin/ left behind, a one-line
  # "Error:", the detail only in client-log.txt, exit 0.
  mock_cli(fake_cli(c(
    'mkdir -p "$3/.mergin"',
    'printf "ab" > "$3/a.qgs"',
    'echo "Traceback detail xyz" > "$3/.mergin/client-log.txt"',
    'echo "Error: connection reset"',
    "exit 0"
  )))
  parent <- withr::local_tempdir()
  target <- fs::path(parent, "proj")
  expect_error(mm_download("ns/proj", target),
               "connection reset.*Traceback detail xyz.*was removed")
  # Left in place it would block every retry.
  expect_false(fs::dir_exists(target))
  expect_no_staging(parent)
})

test_that("a non-zero exit with an incomplete copy is refused and cleaned up", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  mock_cli(fake_cli(c('mkdir -p "$3/.mergin"', 'echo "Traceback: kaboom"',
                      "exit 3")))
  parent <- withr::local_tempdir()
  target <- fs::path(parent, "proj")
  expect_error(mm_download("ns/proj", target),
               "exited 3.*did not complete.*kaboom")
  expect_no_staging(parent)
})

test_that("a non-zero exit with a complete copy keeps it and warns", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  # mergin.json is written only after every file is in place, so a crash
  # after that point leaves a good copy; the disk is the verdict.
  mock_cli(fake_cli(c(complete_copy, 'echo "Segfault at exit"', "exit 3")))
  parent <- withr::local_tempdir()
  target <- fs::path(parent, "proj")
  expect_warning(mm_download("ns/proj", target),
                 "exited 3.*complete on disk.*Segfault at exit")
  expect_equal(mm_local_version(target), "v5")
  expect_no_staging(parent, target)
})

test_that("a path created while downloading is not displaced or deleted", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  # Something else creates the target between mm's check and the rename.
  mock_cli(fake_cli(c(
    'mkdir -p "$(dirname "$(dirname "$3")")/proj"',
    'echo "theirs" > "$(dirname "$(dirname "$3")")/proj/theirs.txt"',
    complete_copy
  )))
  parent <- withr::local_tempdir()
  target <- fs::path(parent, "proj")
  expect_error(mm_download("ns/proj", target),
               "appeared while.*verified copy was left at")
  expect_equal(as.character(fs::dir_ls(target)),
               as.character(fs::path(target, "theirs.txt")))
  # The verified copy is kept, not discarded.
  reserve <- setdiff(fs::dir_ls(parent), target)
  expect_length(reserve, 1)
  expect_equal(mm_local_version(fs::path(reserve, "proj")), "v5")
})

test_that("a copy that cannot be renamed into place is kept", {
  skip_on_os("windows")
  skip_if(Sys.info()[["user"]] == "root", "root ignores directory modes")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  mock_cli(fake_cli(complete_copy))
  parent <- withr::local_tempdir()
  check <- mm_download_check
  # The parent turns read-only after the copy is verified, so the rename fails.
  local_mocked_bindings(mm_download_check = function(...) {
    out <- check(...)
    Sys.chmod(parent, "0555")
    out
  })
  withr::defer(Sys.chmod(parent, "0755"))
  target <- fs::path(parent, "proj")
  expect_error(mm_download("ns/proj", target),
               "could not be written.*verified copy was left at")
  Sys.chmod(parent, "0755")
  expect_false(fs::dir_exists(target))
  reserve <- fs::dir_ls(parent)
  expect_equal(mm_local_version(fs::path(reserve, "proj")), "v5")
})

test_that("a symlink planted at the staging path is not followed on discard", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  # The staging name is visible in `ps`; something replaces it with a link to
  # someone else's directory before the CLI checks for it.
  mock_cli(fake_cli(c(
    'victim="$(dirname "$(dirname "$3")")/victim"',
    'mkdir -p "$victim" && echo keep > "$victim/keep.txt"',
    'ln -s "$victim" "$3"',
    'echo "Error: Project directory already exists"'
  )))
  parent <- withr::local_tempdir()
  expect_error(mm_download("ns/proj", fs::path(parent, "proj")),
               "did not complete.*was removed")
  expect_true(fs::file_exists(fs::path(parent, "victim", "keep.txt")))
  expect_no_staging(parent, fs::path(parent, "victim"))
})

test_that("an interrupt leaves the partial download in place", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  mock_cli(fake_cli(complete_copy))
  local_mocked_bindings(mm_download_check = function(...) {
    signalCondition(structure(list(message = "", call = NULL),
                              class = c("interrupt", "condition")))
  })
  parent <- withr::local_tempdir()
  target <- fs::path(parent, "proj")
  expect_error(mm_download("ns/proj", target), "interrupted")
  expect_false(fs::dir_exists(target))
  expect_length(fs::dir_ls(parent), 1)
})

test_that("a reservation replaced by a symlink is left alone", {
  skip_on_os("windows")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  # Someone with write access to the parent swaps the reservation itself for a
  # link to their directory.
  mock_cli(fake_cli(c(
    'reserve="$(dirname "$3")"',
    'victim="$(dirname "$reserve")/victim"',
    'mkdir -p "$victim" && echo keep > "$victim/keep.txt"',
    'rm -rf "$reserve" && ln -s "$victim" "$reserve"'
  )))
  parent <- withr::local_tempdir()
  expect_error(mm_download("ns/proj", fs::path(parent, "proj")),
               "no longer the directory this call created")
  expect_true(fs::file_exists(fs::path(parent, "victim", "keep.txt")))
})

test_that("a failed removal keeps the original error and says so", {
  skip_on_os("windows")
  skip_if(Sys.info()[["user"]] == "root", "root can delete a read-only dir")
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  # A partial copy whose directory cannot be emptied.
  mock_cli(fake_cli(c(
    'mkdir -p "$3/.mergin"',
    'echo "Error: disk full"',
    'chmod 0555 "$3"'
  )))
  parent <- withr::local_tempdir()
  withr::defer(for (d in fs::dir_ls(parent, recurse = TRUE, type = "directory")) {
    Sys.chmod(d, "0755")
  })
  expect_error(mm_download("ns/proj", fs::path(parent, "proj")),
               "did not complete.*disk full.*could NOT be removed")
})

test_that("mm_pull points a bare directory at mm_download", {
  withr::local_envvar(MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p")
  expect_error(mm_pull(withr::local_tempdir()), "mm_download")
})
