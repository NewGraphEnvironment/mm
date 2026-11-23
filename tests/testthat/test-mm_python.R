# Python binary resolution.
#
# `inst/python/.venv` is .Rbuildignore'd, so an installed package never has it
# and every Python-backed function was broken for anyone who installed the package
# rather than cloning it. Resolution now falls through
# option -> package venv -> uv tool -> PATH, per binary.

# Precedence ----------------------------------------------------------------

test_that("a binary resolves option > package venv > uv tool > PATH", {
  local_no_venvs()
  path_dir <- local_bin_dir("mergin")
  uv_root <- local_venv("mergin", name = "mergin-client")
  pkg_root <- local_venv("mergin", name = ".venv")
  opt_root <- local_venv("mergin", name = "user_venv")

  # Tiers are switched on one at a time, lowest first, so each assertion
  # proves the tier above it actually takes precedence.
  withr::local_path(path_dir, action = "replace")
  expect_equal(mm:::.mm_python_bin("mergin"),
               as.character(fs::path(path_dir, "mergin")))

  # uv tool beats PATH - and is reachable in a GUI R session, where PATH does
  # not include ~/.local/bin
  withr::local_envvar(list(UV_TOOL_DIR = as.character(fs::path_dir(uv_root))))
  expect_equal(mm:::.mm_python_bin("mergin"),
               as.character(fs::path(uv_root, "bin", "mergin")))

  local_mocked_bindings(
    .mm_pkg_python = function() as.character(fs::path_dir(pkg_root))
  )
  expect_equal(mm:::.mm_python_bin("mergin"),
               as.character(fs::path(pkg_root, "bin", "mergin")))

  withr::local_options(list(mm.python_venv = as.character(opt_root)))
  expect_equal(mm:::.mm_python_bin("mergin"),
               as.character(fs::path(opt_root, "bin", "mergin")))
})

test_that("a root without the requested binary is skipped, not fatal", {
  local_no_venvs()
  path_dir <- local_bin_dir("rio")
  # option venv holds mergin but not rio
  opt_root <- local_venv("mergin", name = "user_venv")

  withr::local_options(list(mm.python_venv = as.character(opt_root)))
  withr::local_path(path_dir, action = "prefix")

  expect_equal(mm:::.mm_python_bin("mergin"),
               as.character(fs::path(opt_root, "bin", "mergin")))
  expect_equal(mm:::.mm_python_bin("rio"),
               as.character(fs::path(path_dir, "rio")))
})

test_that("a directory without pyvenv.cfg is not treated as a venv", {
  local_no_venvs()
  not_a_venv <- local_venv("mergin", marker = FALSE, name = "looks_like_venv")
  withr::local_options(list(mm.python_venv = as.character(not_a_venv)))

  expect_warning(res <- mm:::.mm_python_bin("mergin", required = FALSE),
                 "mm.python_venv")
  expect_null(res)
})

# Guards --------------------------------------------------------------------

test_that("an unusable mm.python_venv warns and falls through", {
  local_no_venvs()
  path_dir <- local_bin_dir("mergin")
  withr::local_path(path_dir, action = "prefix")
  withr::local_options(list(mm.python_venv = "/no/such/venv"))

  expect_warning(res <- mm:::.mm_python_bin("mergin"), "mm.python_venv")
  expect_equal(res, as.character(fs::path(path_dir, "mergin")))
})

test_that("a malformed mm.python_venv warns rather than erroring", {
  # nzchar() happily accepts a number or a list, so without a type check
  # fs::path_expand() raises "argument is not a character vector" from deep
  # inside a mergin call, naming nothing the user can act on.
  local_no_venvs()
  path_dir <- local_bin_dir("mergin")
  withr::local_path(path_dir, action = "prefix")
  expected <- as.character(fs::path(path_dir, "mergin"))

  for (bad in list(5, TRUE, list("/x"), c("/a", "/b"), NA_character_)) {
    withr::local_options(list(mm.python_venv = bad))
    expect_warning(res <- mm:::.mm_python_bin("mergin"), "mm.python_venv")
    expect_equal(res, expected)
  }
})

test_that("an unreadable uv tools dir does not abort resolution", {
  # fs::dir_exists() is TRUE for a directory with no read permission and
  # fs::dir_ls() then throws EACCES. Failing to enumerate one discovery tier
  # must not take down every Python-backed function.
  local_no_venvs()
  tools <- withr::local_tempdir("mmlocked_")
  fs::dir_create(fs::path(tools, "mergin-client"))
  Sys.chmod(tools, "0000")
  withr::defer(Sys.chmod(tools, "0755"))
  skip_if(file.access(tools, 4) == 0, "cannot make a directory unreadable")

  path_dir <- local_bin_dir("mergin")
  withr::local_path(path_dir, action = "prefix")
  withr::local_envvar(list(UV_TOOL_DIR = as.character(tools)))

  expect_equal(mm:::.mm_python_bin("mergin"),
               as.character(fs::path(path_dir, "mergin")))
})

test_that("an empty system.file() never yields a '/.venv' candidate", {
  local_no_venvs()
  # system.file() returns "" when the package is not installed; file.path()
  # would silently turn that into the absolute path "/.venv/bin/mergin".
  local_mocked_bindings(.mm_pkg_python = function() "")
  expect_silent(res <- mm:::.mm_python_bin("mergin", required = FALSE))
  expect_null(res)
  expect_false(any(grepl("^/[.]venv", mm:::.mm_venv_dirs())))
})

test_that("required = FALSE returns NULL; required = TRUE names a real fix", {
  local_no_venvs()
  pkg_python <- withr::local_tempdir("mmpkg_")
  local_mocked_bindings(.mm_pkg_python = function() as.character(pkg_python))

  expect_null(mm:::.mm_python_bin("mergin", required = FALSE))

  err <- expect_error(mm:::.mm_python_bin("mergin"), "mergin")
  msg <- conditionMessage(err)
  # Every suggested command has to be one the user can actually run. The old
  # message said `uv sync --project inst/python`, a path that does not exist
  # in an installed package.
  expect_match(msg, "uv tool install mergin-client", fixed = TRUE)
  expect_match(msg, paste0("uv sync --project ", pkg_python), fixed = TRUE)
  expect_match(msg, "mm.python_venv", fixed = TRUE)
  expect_false(grepl("inst/python", msg, fixed = TRUE))
})

# python is special ---------------------------------------------------------

test_that("python resolves inside the venv, not to the base interpreter", {
  # Regression: a venv's `python` is a symlink OUT of the venv, so
  # dirname(dirname(realpath(bin))) yields the base interpreter and
  # `import mergin` fails. Resolution must not follow the link.
  local_no_venvs()
  root <- local_venv(c("mergin"), python = "symlink", name = ".venv")
  local_mocked_bindings(
    .mm_pkg_python = function() as.character(fs::path_dir(root))
  )

  res <- mm:::.mm_python_bin("python")
  expect_equal(res, as.character(fs::path(root, "bin", "python")))
  expect_true(fs::path_has_parent(res, root))
  expect_false(grepl("base_interpreter", res, fixed = TRUE))
})

test_that("python comes from the venv that provides mergin", {
  # Regression, caught on a real machine and not by the fixtures above: a
  # `uv tool` root holds one tool's deps only, and they are searched in
  # directory order. `another-tool` sorts before `mergin-client` and has a
  # perfectly good `bin/python` - which cannot `import mergin`.
  local_no_venvs()
  tools <- withr::local_tempdir("mmtools_")
  for (t in c("another-tool", "zz-tool")) {
    root <- fs::path(tools, t)
    fs::dir_create(fs::path(root, "bin"))
    writeLines("home = /nowhere", fs::path(root, "pyvenv.cfg"))
    .stub_bin(fs::path(root, "bin", "python"))
  }
  right <- fs::path(tools, "mergin-client")
  fs::dir_create(fs::path(right, "bin"))
  writeLines("home = /nowhere", fs::path(right, "pyvenv.cfg"))
  .stub_bin(fs::path(right, "bin", "mergin"))
  .stub_bin(fs::path(right, "bin", "python"))

  withr::local_envvar(list(UV_TOOL_DIR = as.character(tools)))

  expect_equal(mm:::.mm_python_bin("python"),
               as.character(fs::path(right, "bin", "python")))
})

test_that("python is NULL when no venv provides mergin", {
  local_no_venvs()
  # a venv with python but no mergin must not be offered as the interpreter
  root <- local_venv(character(0), python = "file", name = "another-tool")
  withr::local_envvar(list(UV_TOOL_DIR = as.character(fs::path_dir(root))))

  expect_null(mm:::.mm_python_bin("python", required = FALSE))
  expect_equal(mm:::.mm_python_bin("nonexistent_tool", required = FALSE), NULL)
})

test_that("no spelling of python is taken from bare PATH", {
  # A PATH python has neither mergin nor pygeodiff, and the failure surfaces
  # as a JSON parse error deep inside mm_resolve_version(). Better to
  # fail here with the install hint. `python3` must not be a way around it.
  local_no_venvs()
  path_dir <- local_bin_dir(c("python", "python3", "python3.12"))
  withr::local_path(path_dir, action = "prefix")

  for (name in c("python", "python3", "python3.12")) {
    expect_null(mm:::.mm_python_bin(name, required = FALSE))
    # ...and the failure names the package that actually provides an
    # interpreter with mergin in it, not `uv tool install python3`.
    expect_match(paste(mm:::.mm_python_missing(name), collapse = "\n"),
                 "uv tool install mergin-client", fixed = TRUE)
  }
})
