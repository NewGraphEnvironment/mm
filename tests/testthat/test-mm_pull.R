# mm_pull() against the fake Mergin: the CLI exits 0 on most failures, so the
# verdict is the local version against the server's, read before the call.

test_that("a pull that brings the copy level with the server passes", {
  f <- local_fake_mergin(server_versions = 3, local_version = 1)
  out <- mm_pull(f$path)
  expect_equal(mm_local_version(f$path), "v3")
  expect_true(any(grepl("Done", out)))
})

test_that("a pull with nothing to do passes", {
  f <- local_fake_mergin(server_versions = 2)
  expect_no_error(mm_pull(f$path))
  expect_equal(mm_local_version(f$path), "v2")
})

test_that("each exit-0 failure the client prints is an error", {
  for (mode in c("error", "login", "invalid", "unhandled", "cancel")) {
    f <- local_fake_mergin(server_versions = 1, pull = mode)
    expect_error(mm_pull(f$path), "mm_pull\\(\\): mergin pull did not complete",
                 info = mode)
  }
})

test_that("a pull that prints Done and moves nothing is an error", {
  f <- local_fake_mergin(server_versions = 3, local_version = 1, pull = "silent")
  expect_error(mm_pull(f$path), "local copy is at v1.*server was at v3")
})

test_that("the unfinished pull state is an error that says to pull again", {
  f <- local_fake_mergin(server_versions = 3, local_version = 1,
                         pull = "unfinished")
  err <- expect_error(mm_pull(f$path), "unfinished pull state")
  expect_match(conditionMessage(err), "pull again")
  expect_match(conditionMessage(err), "Do not take a fresh copy")
})

test_that("a crash is an error carrying the exit status", {
  f <- local_fake_mergin(server_versions = 3, local_version = 1, pull = "crash")
  expect_error(mm_pull(f$path), "exit 139")
})

test_that("a server that cannot be asked stops the pull before it runs", {
  f <- local_fake_mergin(server_versions = 3, local_version = 1,
                         helper_down = TRUE)
  expect_error(mm_pull(f$path), "nothing was pulled")
  # Mode "ok" would have moved the copy to v3: the CLI never ran.
  expect_equal(mm_local_version(f$path), "v1")
})

test_that("an up-to-date copy does not pass a call that never ran", {
  # A bad MERGIN_AUTH: exit 0, no failure pattern, nothing moved.
  f <- local_fake_mergin(server_versions = 2, pull = "token")
  expect_error(mm_pull(f$path), "did not complete.*Auth token error")
})

test_that("a version moved with no finished pull logged is an error", {
  f <- local_fake_mergin(server_versions = 3, local_version = 1, pull = "nolog")
  expect_error(mm_pull(f$path), "logged no finished pull for it")
})

test_that("a server behind the local metadata stops the pull before it runs", {
  f <- local_fake_mergin(server_versions = 1, local_version = 3)
  expect_error(mm_pull(f$path), "server is at v1, behind the local v3")
  expect_equal(mm_local_version(f$path), "v3")
})

test_that("the pull returns the CLI output without the runner's attributes", {
  f <- local_fake_mergin(server_versions = 2, local_version = 1)
  out <- mm_pull(f$path)
  expect_null(attributes(out))
})

test_that("the helper asks the server by the project's id, by name only without one", {
  # A pull on a server with v2 pull asks by id, so a project renamed on the
  # server still pulls; a read by the stored name would 404 and stop it.
  py <- mm:::.mm_python_bin("python", required = FALSE)
  skip_if(is.null(py), "no python providing mergin/pygeodiff")
  root <- withr::local_tempdir()
  new <- file.path(root, "new"); old <- file.path(root, "old")
  for (d in c(new, old)) dir.create(file.path(d, ".mergin"), recursive = TRUE)
  id <- "0b5e5b2c-1d2e-4f3a-9b8c-7d6e5f4a3b2c"
  jsonlite::write_json(list(name = "p", id = id, version = "v4",
                            workspace = list(name = "ns")),
                       file.path(new, ".mergin", "mergin.json"), auto_unbox = TRUE)
  jsonlite::write_json(list(name = "ns/p", version = "v4"),
                       file.path(old, ".mergin", "mergin.json"), auto_unbox = TRUE)
  drv <- withr::local_tempfile(fileext = ".py")
  res <- withr::local_tempfile(fileext = ".json")
  writeLines(c(
    "import importlib.util, json, sys",
    "spec = importlib.util.spec_from_file_location('mh', sys.argv[1])",
    "mh = importlib.util.module_from_spec(spec)",
    "spec.loader.exec_module(mh)",
    "class Fake:",
    "    def project_info(self, key, *a, **kw):",
    "        return {'version': 'v9'}",
    "out = {k: mh._server_version(Fake(), p) for k, p in (('new', sys.argv[3]), ('old', sys.argv[4]))}",
    "with open(sys.argv[2], 'w') as fh:",
    "    json.dump(out, fh)"
  ), drv)
  out <- system2(py, c(shQuote(drv), shQuote(mm_py_script("mergin_history.py")),
                       shQuote(res), shQuote(new), shQuote(old)),
                 stdout = TRUE, stderr = TRUE)
  expect_true(file.exists(res), info = paste(out, collapse = "\n"))
  got <- jsonlite::fromJSON(res)
  expect_equal(got$new$asked, id)
  expect_equal(got$new$version, "v9")
  expect_equal(got$old$asked, "ns/p")
})
