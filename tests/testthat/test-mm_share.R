# mm_share() against the fake Mergin: share-add prints a failed login and
# exits 0, so the grant is read back from the project's collaborators.

test_that("a grant that lands passes", {
  f <- local_fake_mergin()
  expect_equal(mm_share("ns/p", "bob", "writer"), "bob")
  acc <- f$read()$access
  expect_true("bob" %in% unlist(acc$writers))
})

test_that("editor is a role mm_share() can grant", {
  f <- local_fake_mergin()
  expect_no_error(mm_share("ns/p", "bob", "editor"))
  expect_true("bob" %in% unlist(f$read()$access$editors))
})

test_that("a failed login that exits 0 is an error", {
  f <- local_fake_mergin(share_add = "login")
  expect_error(mm_share("ns/p", "bob", "writer"),
               "not listed on ns/p as writer or above")
})

test_that("a share-add that does nothing is an error that names usernames", {
  f <- local_fake_mergin(share_add = "silent")
  err <- expect_error(mm_share("ns/p", "bob", "reader"), "not listed")
  expect_match(conditionMessage(err), "username, not an email")
})

test_that("a traceback (a refused role, a missing project) is an error", {
  f <- local_fake_mergin(share_add = "traceback")
  expect_error(mm_share("ns/p", "bob", "editor"),
               "exit 1.*Unsupported permission level")
})

test_that("a lower role than asked is an error that says what is held", {
  f <- local_fake_mergin(share_add = "silent", access = list(
    owners = list("me"), writers = list("me"), editors = list("me"),
    readers = list("me", "bob")
  ))
  expect_error(mm_share("ns/p", "bob", "writer"), "holds reader")
})

test_that("a higher role already held passes with a warning", {
  f <- local_fake_mergin(access = list(
    owners = list("me", "bob"), writers = list("me", "bob"),
    editors = list("me", "bob"), readers = list("me", "bob")
  ))
  expect_warning(mm_share("ns/p", "bob", "reader"), "already holds owner")
})

test_that("the username is compared without regard to case", {
  f <- local_fake_mergin(share_add = "silent", access = list(
    owners = list("me"), writers = list("me", "Bob"),
    editors = list("me", "Bob"), readers = list("me", "Bob")
  ))
  expect_no_error(mm_share("ns/p", "bob", "writer"))
})

test_that("a grant that cannot be read back says the share is unverified", {
  f <- local_fake_mergin(helper_down = TRUE)
  expect_error(mm_share("ns/p", "bob", "writer"), "could not be verified")
})
