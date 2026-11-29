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
  expect_error(mm_pull(f$path), "no version of ns/p at or after the local v3")
  expect_equal(mm_local_version(f$path), "v3")
})

test_that("the pull returns the CLI output without the runner's attributes", {
  f <- local_fake_mergin(server_versions = 2, local_version = 1)
  out <- mm_pull(f$path)
  expect_null(attributes(out))
})
