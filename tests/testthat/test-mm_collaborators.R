# mm_collaborators() reads the access lists through the helper, so a failure
# is an error rather than the empty tibble `mergin share` used to yield.

test_that("each user appears once, with the highest role held", {
  f <- local_fake_mergin(access = list(
    owners = list("me"), writers = list("me", "w"),
    editors = list("me", "w", "e"), readers = list("me", "w", "e", "r")
  ))
  out <- mm_collaborators("ns/p")
  expect_equal(out$user, c("me", "w", "e", "r"))
  expect_equal(out$permissions, c("owner", "writer", "editor", "reader"))
  expect_equal(unique(out$project), "ns/p")
})

test_that("a server without the editor role gives no duplicate readers", {
  # `mergin share` printed every owner and writer again as a reader here.
  f <- local_fake_mergin(access = list(
    owners = list("me"), writers = list("me", "w"),
    readers = list("me", "w", "r")
  ))
  out <- mm_collaborators("ns/p")
  expect_equal(out$user, c("me", "w", "r"))
  expect_equal(out$permissions, c("owner", "writer", "reader"))
})

test_that("a project with nobody listed is an empty tibble of the right shape", {
  f <- local_fake_mergin(access = list(owners = list(), writers = list(),
                                       readers = list()))
  out <- mm_collaborators("ns/p")
  expect_equal(nrow(out), 0)
  expect_named(out, c("project", "user", "permissions"))
})

test_that("a namespace reads every project mm_list() finds", {
  f <- local_fake_mergin(projects = list("ns/p", "ns/q", "other/z"))
  out <- mm_collaborators(namespace = "ns")
  expect_equal(unique(out$project), c("ns/p", "ns/q"))
})

test_that("access that cannot be read is an error, not an empty result", {
  f <- local_fake_mergin(helper_down = TRUE)
  expect_error(mm_collaborators("ns/p"), "collaborators failed")
})

test_that("a record without the access lists is an error", {
  expect_error(mm_access_to_tibble(list(owners = list()), "ns/p"),
               "no owners, writers and readers")
  expect_error(mm_access_to_tibble("x", "ns/p"),
               "no owners, writers and readers")
})

test_that("the helper's collaborators emits the client's access lists", {
  py <- mm:::.mm_python_bin("python", required = FALSE)
  skip_if(is.null(py), "no python providing mergin/pygeodiff")
  drv <- withr::local_tempfile(fileext = ".py")
  res <- withr::local_tempfile(fileext = ".json")
  writeLines(c(
    "import importlib.util, io, json, sys, types",
    "spec = importlib.util.spec_from_file_location('mh', sys.argv[1])",
    "mh = importlib.util.module_from_spec(spec)",
    "spec.loader.exec_module(mh)",
    "class Fake:",
    "    asked = None",
    "    def project_user_permissions(self, project):",
    "        Fake.asked = project",
    "        return {'owners': ['me'], 'writers': ['me'], 'readers': ['me', 'r']}",
    "mh.build_client = lambda: Fake()",
    "buf = io.StringIO(); real = sys.stdout; sys.stdout = buf",
    "mh.cmd_collaborators(types.SimpleNamespace(project='ns/p'))",
    "sys.stdout = real",
    "with open(sys.argv[2], 'w') as fh:",
    "    json.dump({'asked': Fake.asked, 'out': json.loads(buf.getvalue())}, fh)"
  ), drv)
  out <- system2(py, c(shQuote(drv), shQuote(mm_py_script("mergin_history.py")),
                       shQuote(res)), stdout = TRUE, stderr = TRUE)
  expect_true(file.exists(res), info = paste(out, collapse = "\n"))
  got <- jsonlite::fromJSON(res, simplifyDataFrame = FALSE)
  expect_equal(got$asked, "ns/p")
  tb <- mm_access_to_tibble(got$out, "ns/p")
  expect_equal(tb$user, c("me", "r"))
  expect_equal(tb$permissions, c("owner", "reader"))
})
