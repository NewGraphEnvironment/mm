# build_client() in inst/python/scripts/mergin_history.py: the helper must ask
# the server the CLI acts on, which the CLI reads from MERGIN_URL.

run_build_client <- function(env) {
  py <- mm:::.mm_python_bin("python", required = FALSE)
  skip_if(is.null(py), "no python providing mergin/pygeodiff")
  drv <- withr::local_tempfile(fileext = ".py")
  res <- withr::local_tempfile(fileext = ".json")
  writeLines(c(
    "import importlib.util, json, sys",
    "spec = importlib.util.spec_from_file_location('mh', sys.argv[1])",
    "mh = importlib.util.module_from_spec(spec)",
    "spec.loader.exec_module(mh)",
    "class Rec:",
    "    def __init__(self, **kw):",
    "        self.kw = kw",
    "mh.MerginClient = Rec",
    "with open(sys.argv[2], 'w') as fh:",
    "    json.dump(mh.build_client().kw, fh)"
  ), drv)
  withr::local_envvar(env)
  out <- system2(py, c(shQuote(drv), shQuote(mm_py_script("mergin_history.py")),
                       shQuote(res)), stdout = TRUE, stderr = TRUE)
  if (!file.exists(res)) stop(paste(out, collapse = "\n"))
  jsonlite::fromJSON(res)
}

test_that("the helper's client uses MERGIN_URL, by either login", {
  kw <- run_build_client(c(MERGIN_URL = "https://mergin.example.org",
                           MERGIN_USERNAME = "u", MERGIN_PASSWORD = "p",
                           MERGIN_AUTH = NA))
  expect_equal(kw$url, "https://mergin.example.org")
  kw <- run_build_client(c(MERGIN_URL = "https://mergin.example.org",
                           MERGIN_USERNAME = NA, MERGIN_PASSWORD = NA,
                           MERGIN_AUTH = "Bearer t"))
  expect_equal(kw$url, "https://mergin.example.org")
})

test_that("without MERGIN_URL the client is left on its default server", {
  for (v in list(NA, "")) {
    kw <- run_build_client(c(MERGIN_URL = v, MERGIN_USERNAME = "u",
                             MERGIN_PASSWORD = "p"))
    expect_null(kw$url)
  }
})
