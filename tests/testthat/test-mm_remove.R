# mm_remove() against the fake Mergin: remove prints its failures and exits 0,
# so the verdict is the CLI's success line and the project gone from the list.

test_that("a removal that lands passes", {
  f <- local_fake_mergin(projects = list("ns/p", "ns/q"))
  expect_equal(mm_remove("ns/p", confirm = TRUE), "ns/p")
  expect_equal(unlist(f$read()$projects), "ns/q")
})

test_that("each exit-0 failure the client prints is an error", {
  for (mode in c("error", "login", "unhandled", "missing_auth")) {
    f <- local_fake_mergin(remove = mode)
    expect_error(mm_remove("ns/p", confirm = TRUE),
                 "mm_remove\\(\\): mergin remove did not remove ns/p",
                 info = mode)
  }
})

test_that("a name that was never there is an error, though it is not listed", {
  # The server answers 404 and the CLI exits 0; the listing alone would agree
  # the project is gone.
  f <- local_fake_mergin(projects = list(), remove = "error")
  expect_error(mm_remove("ns/p", confirm = TRUE), "HTTP Error: 404")
})

test_that("a project still listed after the CLI said removed is an error", {
  f <- local_fake_mergin(remove = "silent")
  expect_error(mm_remove("ns/p", confirm = TRUE), "still listed")
})

test_that("a listing that cannot be read says the removal is unverified", {
  f <- local_fake_mergin(helper_down = TRUE)
  expect_error(mm_remove("ns/p", confirm = TRUE), "could not be verified")
})
