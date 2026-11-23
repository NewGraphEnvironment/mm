test_that("the package loads and documents itself", {
  expect_true("mm" %in% loadedNamespaces())
  expect_identical(utils::packageDescription("mm")$Package, "mm")
})
