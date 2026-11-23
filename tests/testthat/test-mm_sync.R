# mm_push() and mm_sync() end to end through a fake Mergin
# (helper-mergin_fake.R): the real runner, log slicing and verification, with
# no mergin-client and no network.

skip_if_not(nzchar(Sys.which("sh")))

test_that("sync uploads 150 changes in two batches and returns the last version", {
  fk <- local_fake_mergin(n_pending = 150)
  v <- suppressMessages(mm_sync(fk$path))
  st <- fk$read()
  expect_equal(as.character(v), "v3")
  expect_length(st$pending, 0)
  expect_length(st$server, 3)
  expect_length(st$server[[2]]$paths, 100)
  expect_length(st$server[[3]]$paths, 50)
  expect_equal(mm_local_version(fk$path), "v3")
})

test_that("push sends one batch of a large change set and warns that the rest remain", {
  fk <- local_fake_mergin(n_pending = 150)
  expect_warning(
    v <- suppressMessages(mm_push(fk$path)),
    "50 local changes remain.*mm_sync"
  )
  expect_equal(as.character(v), "v2")
})

test_that("a push that fits one batch returns its version without a warning", {
  fk <- local_fake_mergin(n_pending = 3)
  expect_no_warning(v <- suppressMessages(mm_push(fk$path)))
  expect_equal(as.character(v), "v2")
})

test_that("sync with nothing to push returns the pulled version", {
  fk <- local_fake_mergin(n_pending = 0, server_versions = 4)
  # The local copy is behind: it is at v2 while the server has v4.
  meta <- file.path(fk$path, ".mergin", "mergin.json")
  jsonlite::write_json(list(name = "p", namespace = "ns", version = "v2"),
                       meta, auto_unbox = TRUE)
  v <- suppressMessages(mm_sync(fk$path))
  expect_equal(as.character(v), "v4")
})

test_that("a phone pushing just after the sync does not fail it", {
  fk <- local_fake_mergin(n_pending = 5, phone_after = TRUE)
  v <- suppressMessages(mm_sync(fk$path))
  expect_equal(as.character(v), "v2")
  expect_length(fk$read()$server, 3)
})

test_that("a pull between batches is reported and the sync still verifies", {
  fk <- local_fake_mergin(n_pending = 150, phone_between = TRUE)
  expect_message(v <- mm_sync(fk$path), "Pulled between batches")
  expect_equal(as.character(v), "v4")
  expect_equal(fk$read()$server[[3]]$author, "phone")
})

test_that("a conflicted copy created by a pull raises a warning", {
  fk <- local_fake_mergin(n_pending = 2, server_versions = 1)
  st <- fk$read()
  st$server[[2]] <- list(name = "v2", author = "phone", paths = list("x.txt"))
  st$conflict_on_pull <- TRUE
  jsonlite::write_json(st, fk$state, auto_unbox = TRUE)
  expect_warning(suppressMessages(mm_sync(fk$path)),
                 "conflicted copy.*form_x \\(conflicted copy, me v3\\)\\.gpkg")
})

for (mode in c("error", "login", "invalid", "unhandled", "cancel", "silent")) {
  test_that(paste("an exit-0 sync failure stops:", mode), {
    fk <- local_fake_mergin(n_pending = 3, sync = mode)
    expect_error(suppressMessages(mm_sync(fk$path)),
                 "mergin sync did not complete")
  })
}

test_that("changes left after a sync that reported success stop it", {
  fk <- local_fake_mergin(n_pending = 150, sync = "stops_early")
  expect_error(suppressMessages(mm_sync(fk$path)),
               "50 local changes remain after the sync")
})

test_that("a stale push line in the log is never returned", {
  # The log already holds "new project version v99" from an earlier run.
  fk <- local_fake_mergin(n_pending = 0, server_versions = 2)
  v <- suppressMessages(mm_sync(fk$path))
  expect_equal(as.character(v), "v2")
  fk2 <- local_fake_mergin(n_pending = 0, server_versions = 2, push = "stale_log")
  v2 <- suppressMessages(mm_push(fk2$path))
  expect_equal(as.character(v2), "v2")
})

# The push verifier, through the same harness ---------------------------

test_that("an exit-0 push failure is an error, not NA", {
  fk <- local_fake_mergin(n_pending = 3, push = "error")
  expect_error(suppressMessages(mm_push(fk$path)),
               "did NOT create a new version")
})

test_that("a push the server never recorded is an error even with no error line", {
  fk <- local_fake_mergin(n_pending = 3, push = "silent")
  expect_error(suppressMessages(mm_push(fk$path)),
               "did NOT create a new version.*3 local changes pending")
})

test_that("the live case: ours on the server, local behind, is named as ours", {
  fk <- local_fake_mergin(n_pending = 3, push = "landed_nolog")
  err <- expect_error(suppressMessages(mm_push(fk$path)),
                      "landed on the server as v2")
  expect_match(conditionMessage(err), "mm_download")
  expect_false(grepl("another machine", conditionMessage(err)))
})

test_that("another machine's version is not taken for ours", {
  fk <- local_fake_mergin(n_pending = 3, push = "other_pushed")
  expect_error(suppressMessages(mm_push(fk$path)),
               "did NOT land.*another machine")
})

test_that("a project the server no longer has gets its own message", {
  fk <- local_fake_mergin(n_pending = 3, push = "silent", helper_404 = TRUE)
  expect_error(suppressMessages(mm_push(fk$path)),
               "not found on the server \\(HTTP 404\\).*stale")
})

test_that("a server that cannot be asked is an error, never NA", {
  fk <- local_fake_mergin(n_pending = 3, push = "silent", helper_down = TRUE)
  expect_error(suppressMessages(mm_push(fk$path)),
               "could not be verified against the server.*server unreachable")
})

# Round 1 of the branch review ---------------------------------------------

test_that("a bumped local version with a failure line is an error, not 'Pushed'", {
  # The client writes mergin.json before applying the push to its base files.
  fk <- local_fake_mergin(n_pending = 3, push = "apply_failed")
  expect_error(suppressMessages(mm_push(fk$path)),
               "landed on the server as v2, but the client reported a failure")
})

test_that("a phone push under the same login is not taken for ours", {
  # Same author, a pending path, but the file uploaded with another checksum.
  fk <- local_fake_mergin(n_pending = 3, push = "phone_same_login")
  expect_error(suppressMessages(mm_push(fk$path)),
               "did NOT land.*another machine")
})

test_that("a failed sync whose batch landed says not to sync again", {
  fk <- local_fake_mergin(n_pending = 150, sync = "landed_error")
  err <- expect_error(suppressMessages(mm_sync(fk$path)),
                      "did not complete")
  expect_match(conditionMessage(err),
               "A batch landed on the server as v2 while the local metadata is at v1")
  expect_match(conditionMessage(err), "Do not run the sync again")
})

test_that("a failed sync that could not apply a version says the base files are stale", {
  fk <- local_fake_mergin(n_pending = 150, sync = "apply_failed")
  expect_error(suppressMessages(mm_sync(fk$path)),
               "did not finish applying it.*mm_download")
})

test_that("a plain failed sync adds no landing claim", {
  fk <- local_fake_mergin(n_pending = 3, sync = "error")
  err <- expect_error(suppressMessages(mm_sync(fk$path)), "did not complete")
  expect_false(grepl("landed", conditionMessage(err)))
})

# Round 2 of the branch review ---------------------------------------------

test_that("a sync killed after a batch landed is diagnosed, not just 'exit 139'", {
  fk <- local_fake_mergin(n_pending = 150, sync = "landed_crash")
  err <- expect_error(suppressMessages(mm_sync(fk$path)),
                      "did not complete \\(exit 139\\)")
  expect_match(conditionMessage(err), "A batch landed on the server as v2")
})

test_that("a push killed after its version landed is verified against the server", {
  fk <- local_fake_mergin(n_pending = 3, push = "landed_crash")
  expect_error(suppressMessages(mm_push(fk$path)),
               "landed on the server as v2")
})

# Enumeration after round 2 -------------------------------------------------

test_that("a push that landed is not reported as failed when counting the rest fails", {
  fk <- local_fake_mergin(n_pending = 3)
  calls <- 0L
  real <- mm_local_changes
  local_mocked_bindings(mm_local_changes = function(path) {
    calls <<- calls + 1L
    if (calls > 1L) stop("HTTP Error: 502") else real(path)
  })
  expect_warning(v <- suppressMessages(mm_push(fk$path)),
                 "landed v2 but could not count")
  expect_equal(as.character(v), "v2")
})

# Round 3 of the branch review ---------------------------------------------

test_that("a sync that crashed after writing its version, before applying it, is diagnosed", {
  # mergin.json is written before the apply; "push finished" only after it.
  fk <- local_fake_mergin(n_pending = 3, sync = "applied_crash")
  err <- expect_error(suppressMessages(mm_sync(fk$path)),
                      "did not complete \\(exit 139\\)")
  expect_match(conditionMessage(err),
               "moved to v2 but the client did not finish applying it")
  expect_match(conditionMessage(err), "v2 is this push")
  expect_match(conditionMessage(err), "Do not run the sync again")
})

test_that("a push that crashed after writing its version is an error, not 'Pushed'", {
  fk <- local_fake_mergin(n_pending = 3, push = "applied_crash")
  expect_error(suppressMessages(mm_push(fk$path)),
               "landed on the server as v2, but the client reported a failure")
})

# Round 4 of the branch review ---------------------------------------------

test_that("the client's unfinished pull state is told to sync again, not to discard the copy", {
  # The local version moves to the PULLED (phone's) version with no
  # "pull finished" line, which the unfinished-apply branch would claim.
  fk <- local_fake_mergin(n_pending = 3, sync = "unfinished_pull")
  err <- expect_error(suppressMessages(mm_sync(fk$path)),
                      "did not complete")
  msg <- conditionMessage(err)
  expect_match(msg, "unfinished pull state.*sync again")
  expect_false(grepl("did not finish applying|Do not run the sync again", msg))
})
