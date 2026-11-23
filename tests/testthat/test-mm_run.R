# mm_run(): one runner, quoting and stderr ------------

# A fake binary: a shell script. system2() runs it through /bin/sh, which is
# exactly the layer that splits an unquoted argument.
fake_bin <- function(body, env = parent.frame()) {
  bin <- withr::local_tempfile(fileext = ".sh", .local_envir = env)
  writeLines(c("#!/bin/sh", body), bin)
  Sys.chmod(bin, "0755")
  bin
}

test_that("a helper's SystemExit text reaches the R error", {
  bin <- fake_bin(c(
    'echo "Traceback (most recent call last):" >&2',
    'echo "SystemExit: File x.gpkg not found in project ns/p at v3" >&2',
    "exit 1"
  ))
  expect_error(
    mm_run(bin, "download-file", what = "mergin_history.py download-file"),
    "File x.gpkg not found in project ns/p at v3"
  )
  expect_error(
    mm_run(bin, "x", what = "thing"),
    "^thing failed \\(exit 1\\)"
  )
})

test_that("py_json carries the helper's message, not only the exit code", {
  bin <- fake_bin(c('echo "Asked ns/p for v9 and the server answered v8" >&2',
                    "exit 2"))
  local_mocked_bindings(
    mm_check_auth = function() invisible(TRUE),
    mm_py_bin = function() bin
  )
  expect_error(
    mm_py_json(c("project-files", "--project", "ns/p"), "the list"),
    "server answered v8"
  )
})

test_that("an argument with a space or a metacharacter arrives as one token", {
  bin <- fake_bin('for a in "$@"; do printf "[%s]\\n" "$a"; done')
  out <- mm_run(
    bin, c("versions", "--project", "ns/my project", "a;b $HOME 'q'"),
    what = "argv"
  )
  expect_equal(
    as.character(out),
    c("[versions]", "[--project]", "[ns/my project]", "[a;b $HOME 'q']")
  )
  expect_identical(attr(out, "status"), 0L)
})

test_that("callers pass raw arguments, so nothing is quoted twice", {
  argv <- withr::local_tempfile()
  bin <- fake_bin(c(
    sprintf('for a in "$@"; do printf "%%s\\n" "$a" >> %s; done', shQuote(argv)),
    'echo "[]"'
  ))
  local_mocked_bindings(
    mm_check_auth = function() invisible(TRUE),
    mm_py_bin = function() bin
  )
  suppressMessages(mm_history("ns/my project"))
  got <- readLines(argv)
  expect_true("ns/my project" %in% got)
  expect_false(any(grepl("^'", got)))
})

test_that("merge = TRUE interleaves stderr into the output", {
  bin <- fake_bin(c("echo out", "echo err >&2", "exit 3"))
  err <- expect_error(
    mm_run(bin, character(), what = "cli", merge = TRUE),
    "cli failed \\(exit 3\\)"
  )
  expect_match(conditionMessage(err), "err")
  out <- mm_run(bin, character(), what = "cli", merge = TRUE,
                        error = FALSE)
  expect_identical(attr(out, "status"), 3L)
  expect_true(all(c("out", "err") %in% out))
})
