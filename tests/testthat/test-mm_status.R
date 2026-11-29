# mm_status() against the fake Mergin: a status the client could not compute
# still exits 0, so the verdict is the report's own headings.

test_that("a status report is returned line by line", {
  f <- local_fake_mergin(n_pending = 2)
  out <- expect_output(mm_status(f$path), "### Local changes:")
  expect_true("### Server changes:" %in% out)
  expect_true("+ f001.txt" %in% out)
})

test_that("each exit-0 failure the client prints is an error, not a status", {
  for (mode in c("error", "login", "invalid", "unhandled", "silent")) {
    f <- local_fake_mergin(status = mode)
    expect_error(mm_status(f$path), "mm_status\\(\\): mergin status did not",
                 info = mode)
  }
})

test_that("the error carries what the client printed", {
  f <- local_fake_mergin(status = "login")
  expect_error(mm_status(f$path), "Unable to log in")
})
