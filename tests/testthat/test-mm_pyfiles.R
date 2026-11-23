# `_project_files()` in inst/python/scripts/mergin_history.py.
#
# Driven with a FAKE CLIENT rather than a mocked transport. The bug was never in
# handling a response - it was in which question got asked - so a test that mocks
# the HTTP layer cannot see it, the same reason `.osm_post_body()` and
# `.aws_url()` are split out as pure functions. `_project_files()` already
# takes `client` as its first argument, so no seam has to be invented.
#
# No network. Needs a python that can `import mergin`, because the script imports
# it at module level - the same guard the diff-local fixture test uses.

# The fake's payloads. `v18` holds FIVE files while the version *record* it would
# have been read from carries ONE, so the two possible answers are separable by
# count and not only by which method was called.
py_driver <- function() {
  c(
    "import importlib.util, json, sys",
    "",
    "spec = importlib.util.spec_from_file_location('mh', sys.argv[1])",
    "mh = importlib.util.module_from_spec(spec)",
    "spec.loader.exec_module(mh)",
    "",
    "HEAD = 'v19'",
    "def files(n):",
    "    return [{'path': 'f%d' % i, 'size': i, 'checksum': 'c%d' % i,",
    "             'mtime': '2026-01-01T00:00:00Z'} for i in range(n)]",
    "",
    "# The server normalises zero padding: v018 -> v18 (measured 2026-09-05).",
    "PAYLOAD = {None: (HEAD, 3), 'v19': ('v19', 3), 'v18': ('v18', 5),",
    "           'v0': ('v0', 0)}",
    "",
    "# The measured key set of a version RECORD. Note there is no 'files'.",
    "RECORD_KEYS = ['author', 'changes', 'changesets', 'created', 'name',",
    "               'namespace', 'project_name', 'project_size', 'user_agent']",
    "",
    "class Fake:",
    "    def __init__(self):",
    "        self.calls = []",
    "        self.version_info_calls = 0",
    "    def project_info(self, project, *a, **kw):",
    "        v_in = kw.get('version')",
    "        self.calls.append({'project': project,",
    "                          'kwargs': sorted(kw.keys()),",
    "                          'version': v_in})",
    "        # The real client guards with `if version:` (client.py:726), so a",
    "        # FALSY version sends no param at all and the server answers HEAD.",
    "        # That is the mechanism, not a server-side quirk - reproduce it.",
    "        key = v_in if v_in else None",
    "        if key is not None and key not in PAYLOAD:",
    "            key = 'v' + str(int(str(key).lstrip('v')))  # server normalises",
    "        v, n = PAYLOAD[key]",
    "        return {'id': 'uuid-1', 'version': v, 'files': files(n)}",
    "    def project_version_info(self, project_id, version):",
    "        # The endpoint the bug reached for, with its MEASURED key set -",
    "        # no 'files' at all, which is what made the changes.added fallback",
    "        # fire and return the files ADDED in a version, not those present.",
    "        self.version_info_calls += 1",
    "        rec = {k: None for k in RECORD_KEYS}",
    "        rec['changes'] = {'added': files(1), 'updated': [], 'removed': []}",
    "        return rec",
    "",
    "out = {}",
    "",
    "c = Fake()",
    "v, f = mh._project_files(c, 'ns/p', None)",
    "out['head'] = {'version': v, 'n': len(f), 'kwargs': c.calls[-1]['kwargs'],",
    "               'version_info_calls': c.version_info_calls}",
    "",
    "c = Fake()",
    "v, f = mh._project_files(c, 'ns/p', 'v18')",
    "out['pinned'] = {'version': v, 'n': len(f), 'kwargs': c.calls[-1]['kwargs'],",
    "                 'asked': c.calls[-1]['version'],",
    "                 'version_info_calls': c.version_info_calls}",
    "",
    "c = Fake()",
    "v, f = mh._project_files(c, 'ns/p', 'v19')",
    "out['at_head'] = {'version': v, 'n': len(f),",
    "                  'version_info_calls': c.version_info_calls}",
    "",
    "c = Fake()",
    "v, f = mh._project_files(c, 'ns/p', 'v018')",
    "out['padded'] = {'version': v, 'n': len(f)}",
    "",
    "c = Fake()",
    "v, f = mh._project_files(c, 'ns/p', 'v0')",
    "out['v0'] = {'version': v, 'n': len(f)}",
    "",
    "# download-file with --version omitted: the query must not carry 'None'.",
    "class Recorder(Fake):",
    "    def __init__(self):",
    "        Fake.__init__(self)",
    "        self.sent = []",
    "    def get(self, path, data=None, headers=None):",
    "        self.sent.append(data)",
    "        class R:",
    "            status = 200",
    "            def read(self):",
    "                return b'x'",
    "        return R()",
    "import types, tempfile, os as _os",
    "c = Recorder()",
    "mh.build_client = lambda: c",
    "a = types.SimpleNamespace(project='ns/p', path='f0', version=None,",
    "                          dest=_os.path.join(tempfile.mkdtemp(), 'o'))",
    "mh.cmd_download_file(a)",
    "out['dl_no_version'] = {'sent_version': c.sent[0]['version']}",
    "",
    "# A payload that lost its 'files' key must not read as an empty project.",
    "class NoFiles(Fake):",
    "    def project_info(self, project, *a, **kw):",
    "        return {'id': 'u', 'version': kw.get('version') or HEAD}",
    "try:",
    "    mh._project_files(NoFiles(), 'ns/p', 'v18')",
    "    out['nofiles'] = {'raised': False, 'msg': ''}",
    "except SystemExit as e:",
    "    out['nofiles'] = {'raised': True, 'msg': str(e)}",
    "",
    "c = Fake()",
    "try:",
    "    mh._project_files(c, 'ns/p', '')",
    "    out['echo'] = {'raised': False, 'msg': ''}",
    "except SystemExit as e:",
    "    out['echo'] = {'raised': True, 'msg': str(e)}",
    "",
    "# To a FILE, not stdout: cmd_download_file prints its dest, and merging",
    "# anything into the stream being parsed is how a payload gets corrupted.",
    "with open(sys.argv[2], 'w') as fh:",
    "    json.dump(out, fh)"
  )
}

run_py_driver <- function() {
  py <- mm:::.mm_python_bin("python", required = FALSE)
  skip_if(is.null(py), "no python providing mergin/pygeodiff")
  drv <- tempfile(fileext = ".py")
  res <- tempfile(fileext = ".json")
  on.exit(unlink(c(drv, res)), add = TRUE)
  writeLines(py_driver(), drv)
  script <- mm_py_script("mergin_history.py")
  out <- system2(py, args = c(shQuote(drv), shQuote(script), shQuote(res)),
                 stdout = TRUE, stderr = TRUE)
  status <- attr(out, "status")
  # Both, deliberately: a python traceback exits non-zero, but an assertion that
  # simply never ran leaves no file behind and exits 0.
  if ((!is.null(status) && status != 0) || !file.exists(res)) {
    stop("driver failed (exit ", status %||% 0L, "):\n",
         paste(out, collapse = "\n"))
  }
  jsonlite::fromJSON(res, simplifyDataFrame = FALSE)
}

test_that("HEAD is read with no version argument at all", {
  res <- run_py_driver()
  # `version = NULL` cannot be passed to the endpoint, so it is the one case
  # that asks the bare question.
  expect_equal(unlist(res$head$kwargs), NULL)
  expect_equal(res$head$version, "v19")
  expect_equal(res$head$n, 3L)
})

test_that("a pinned version returns the FILES AT that version, not the ones added in it", {
  res <- run_py_driver()
  expect_equal(res$pinned$version, "v18")
  # 5 is the listing. 1 is what `changes.added` on the version record holds -
  # the answer the obvious repair returns, and the one that shipped 100 files
  # for a v112 pin holding 1028.
  expect_equal(res$pinned$n, 5L)
  # Not `expect_false(identical(n, 1L))` - jsonlite gives a double, so
  # `identical(1, 1L)` is FALSE whatever the value and that could never fail.
  expect_gt(res$pinned$n, 1)
})

test_that("the pinned read asks project_info with a version, never project_version_info", {
  res <- run_py_driver()
  # The bug and its obvious repair both go through `project_version_info`.
  # Asserting the count is 0 is what fails if either is restored - a count on
  # the answer alone would not separate "asked the right endpoint" from "asked
  # the wrong one and got a plausible number back".
  expect_equal(res$pinned$version_info_calls, 0L)
  expect_equal(res$head$version_info_calls, 0L)
  expect_equal(unlist(res$pinned$kwargs), "version")
  expect_equal(res$pinned$asked, "v18")
})

test_that("asking for the current HEAD by name still goes through the version path", {
  # There is no head special-case any more. Worth pinning, because reinstating
  # one is the tidying that makes `version == head` and `version != head` two
  # code paths again - which is how the non-HEAD one went unexercised.
  res <- run_py_driver()
  expect_equal(res$at_head$version, "v19")
  expect_equal(res$at_head$n, 3L)
  expect_equal(res$at_head$version_info_calls, 0L)
})

test_that("a version the server silently resolves to something else is refused", {
  # The empty string is accepted by the server's own regex and answers HEAD.
  # A pin read from a blank cell must not come back as "whatever is current" -
  # that is the failure this function exists to prevent, wearing a pin's label.
  res <- run_py_driver()
  expect_true(res$echo$raised)
  expect_match(res$echo$msg, "'v19'")
  expect_match(res$echo$msg, "Refusing")
})

test_that("a zero-padded version is the same version, not a substitution", {
  # The server normalises `v018` to `v18` and returns the right listing.
  # Refusing that would be a guard rejecting data the server handled correctly.
  res <- run_py_driver()
  expect_equal(res$padded$version, "v18")
  expect_equal(res$padded$n, 5L)
})

test_that("v0 is accepted, and answers honestly with nothing", {
  # Valid shape, and the server really does report `v0` with no files. Nothing
  # is being invented, so it is not the class the echo guard exists for.
  res <- run_py_driver()
  expect_equal(res$v0$version, "v0")
  expect_equal(res$v0$n, 0L)
})

test_that("download-file with no --version sends the resolved one, never \"None\"", {
  # `args.version` is None when `--version` is omitted, and urlencodes to the
  # literal string "None", which the server's own `^$|^v\\d+$` rejects. The
  # resolved version is in a local variable one line above the query.
  res <- run_py_driver()
  expect_equal(res$dl_no_version$sent_version, "v19")
  # Under the defect this is Python `None` -> JSON null -> R NULL, so a
  # `expect_false(identical(x, "None"))` could never fail. Assert the type.
  expect_type(res$dl_no_version$sent_version, "character")
})

test_that("a payload with no files key is refused, not reported as empty", {
  # `.get("files", [])` would render a lost key as a zero-file listing under a
  # pinned label - the same observable as the bug this change removes, by
  # another route. Measured 2026-09-05 the key is present at every version
  # including `v0`, where it is an empty list, so refusing its ABSENCE cannot
  # false-refuse a genuinely empty version.
  res <- run_py_driver()
  expect_true(res$nofiles$raised)
  expect_match(res$nofiles$msg, "no `files` key")
})
