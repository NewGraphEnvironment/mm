# `local-changes` in inst/python/scripts/mergin_history.py.
#
# Driven against a REAL MerginProject scaffold (a `.mergin/mergin.json` and a
# basefile) with a fake client, so `get_push_changes()` and the editor filter
# are mergin-client's own code. No network: the fake answers `username()` and
# `has_editor_support()`. Needs a python that can `import mergin`.

lc_driver <- function() {
  c(
    "import argparse, contextlib, hashlib, importlib.util, io, json, os, shutil, sqlite3, sys, datetime",
    "",
    "spec = importlib.util.spec_from_file_location('mh', sys.argv[1])",
    "mh = importlib.util.module_from_spec(spec)",
    "spec.loader.exec_module(mh)",
    "root = sys.argv[2]",
    "",
    "def sha1(p):",
    "    return hashlib.sha1(open(p, 'rb').read()).hexdigest()",
    "",
    "def entry(rel):",
    "    p = os.path.join(root, rel)",
    "    return {'path': rel, 'size': os.path.getsize(p), 'checksum': sha1(p),",
    "            'mtime': datetime.datetime.fromtimestamp(os.path.getmtime(p), datetime.timezone.utc).isoformat()}",
    "",
    "os.makedirs(os.path.join(root, '.mergin'))",
    "open(os.path.join(root, 'keep.txt'), 'w').write('same')",
    "open(os.path.join(root, 'edit.txt'), 'w').write('before')",
    "open(os.path.join(root, 'p.qgs'), 'w').write('<qgis/>')",
    "con = sqlite3.connect(os.path.join(root, 'data.gpkg'))",
    "con.execute('CREATE TABLE t (id INTEGER PRIMARY KEY, v TEXT)')",
    "con.execute(\"INSERT INTO t VALUES (1, 'a')\"); con.commit(); con.close()",
    "shutil.copy(os.path.join(root, 'data.gpkg'), os.path.join(root, '.mergin', 'data.gpkg'))",
    "meta = {'name': 'p', 'namespace': 'ns', 'version': 'v1', 'role': sys.argv[3],",
    "        'files': [entry('keep.txt'), entry('edit.txt'), entry('data.gpkg'), entry('p.qgs')]}",
    "meta['files'] = [f for f in meta['files'] if f]",
    "meta['files'].append({'path': 'gone.txt', 'size': 1, 'checksum': 'x', 'mtime': '2026-01-01T00:00:00+00:00'})",
    "json.dump(meta, open(os.path.join(root, '.mergin', 'mergin.json'), 'w'))",
    "# local edits: one update, one geodiff update, 3 adds, one removal (gone.txt absent)",
    "open(os.path.join(root, 'edit.txt'), 'w').write('after')",
    "for i in range(3):",
    "    open(os.path.join(root, 'new%d.txt' % i), 'w').write(str(i))",
    "open(os.path.join(root, 'p.qgs'), 'w').write('<qgis version=\"2\"/>')",
    "con = sqlite3.connect(os.path.join(root, 'data.gpkg'))",
    "con.execute(\"INSERT INTO t VALUES (2, 'b')\"); con.commit(); con.close()",
    "",
    "class Fake:",
    "    def username(self): return 'me'",
    "    def has_editor_support(self): return True",
    "mh.build_client = lambda: Fake()",
    "",
    "buf = io.StringIO()",
    "with contextlib.redirect_stdout(buf):",
    "    mh.cmd_local_changes(argparse.Namespace(path=root))",
    "res = json.loads(buf.getvalue())",
    "res['diff_left'] = sorted(f for f in os.listdir(os.path.join(root, '.mergin')) if '-diff-' in f)",
    "with open(sys.argv[4], 'w') as fh:",
    "    json.dump(res, fh)"
  )
}

run_lc_driver <- function(role) {
  py <- mm:::.mm_python_bin("python", required = FALSE)
  skip_if(is.null(py), "no python providing mergin/pygeodiff")
  drv <- withr::local_tempfile(fileext = ".py")
  res <- withr::local_tempfile(fileext = ".json")
  root <- file.path(withr::local_tempdir(), "proj")
  writeLines(lc_driver(), drv)
  out <- system2(py, args = shQuote(c(drv, mm_py_script("mergin_history.py"),
                                       root, role, res)),
                 stdout = TRUE, stderr = TRUE)
  status <- attr(out, "status")
  if ((!is.null(status) && status != 0) || !file.exists(res)) {
    stop("driver failed (exit ", if (is.null(status)) 0L else status, "):\n",
         paste(out, collapse = "\n"))
  }
  jsonlite::fromJSON(res, simplifyVector = TRUE)
}

test_that("local-changes counts every kind of local change", {
  res <- run_lc_driver("writer")
  expect_equal(res$user, "me")
  expect_equal(sort(res$raw$added), c("new0.txt", "new1.txt", "new2.txt"))
  expect_equal(sort(res$raw$updated), c("data.gpkg", "edit.txt", "p.qgs"))
  expect_equal(res$raw$removed, "gone.txt")
  expect_equal(res$raw$total, 7L)
  # A writer is not filtered.
  expect_equal(res$filtered$total, 7L)
  # Checksums for files uploaded whole, never for a GeoPackage (a diff).
  expect_setequal(names(res$checksums),
                  c("new0.txt", "new1.txt", "new2.txt", "edit.txt", "p.qgs"))
  expect_match(unlist(res$checksums), "^[0-9a-f]{40}$")
})

test_that("an editor's .qgs edit is raw but not remaining", {
  res <- run_lc_driver("editor")
  # `filter_changes()` rewrites the dict it is given in place, so a raw summary
  # read after filtering would also lack p.qgs. Both halves are asserted.
  expect_true("p.qgs" %in% res$raw$updated)
  expect_false("p.qgs" %in% res$filtered$updated)
  expect_equal(res$raw$total, 7L)
  expect_equal(res$filtered$total, 6L)
})

test_that("the GeoPackage changeset scratch file is removed", {
  res <- run_lc_driver("writer")
  # data.gpkg changed through geodiff, so get_push_changes() wrote a
  # `data.gpkg-diff-<uuid>` into .mergin/; the helper deletes it.
  expect_true("data.gpkg" %in% res$raw$updated)
  expect_length(res$diff_left, 0)
})
