# Fake venv fixtures for the Python binary resolver.
#
# The shapes here are the ones that exist in the wild: the package venv built
# by `uv sync`, a `uv tool install` venv, and a bare directory on PATH.

.stub_bin <- function(path) {
  writeLines(c("#!/bin/sh", "exit 0"), path)
  Sys.chmod(path, "0755")
  path
}

#' Build a fake venv root
#'
#' @param bins Console-script stubs to create in `bin/`. These are regular
#'   files with a baked shebang, as pip/uv console scripts really are.
#' @param python One of `"none"`, `"file"`, `"symlink"`. A real venv's `python`
#'   is a **symlink out of the venv** (PEP 405), which is exactly what makes
#'   `realpath()` the wrong way to identify a venv - `"symlink"` reproduces it.
#' @param marker Write `pyvenv.cfg`. `FALSE` gives a directory that looks like
#'   a venv but is not one.
#' @param name Directory name for the root, e.g. `".venv"` or `"mergin-client"`.
#' @return Path to the venv root. Its parent is a fresh tempdir, so
#'   `fs::path_dir(root)` is usable as a package-python dir or `UV_TOOL_DIR`.
local_venv <- function(bins = "mergin", python = c("none", "file", "symlink"),
                       marker = TRUE, name = ".venv",
                       env = parent.frame()) {
  python <- match.arg(python)
  parent <- withr::local_tempdir("mmvenv_", .local_envir = env)
  root <- fs::path(parent, name)
  fs::dir_create(fs::path(root, "bin"))
  if (marker) writeLines("home = /nowhere", fs::path(root, "pyvenv.cfg"))
  for (b in bins) .stub_bin(fs::path(root, "bin", b))

  if (!identical(python, "none")) {
    target <- fs::path(root, "bin", "python")
    if (identical(python, "symlink")) {
      base <- fs::path(parent, "base_interpreter", "bin")
      fs::dir_create(base)
      .stub_bin(fs::path(base, "python3.12"))
      fs::link_create(fs::path(base, "python3.12"), target)
    } else {
      .stub_bin(target)
    }
  }

  root
}

#' A directory holding executables, for the PATH tier
#'
#' Returns the normalized path because `withr::local_path()` normalizes what it
#' puts on PATH - on macOS that rewrites `/var` to `/private/var`, so an
#' un-normalized fixture path would never match what `Sys.which()` reports.
local_bin_dir <- function(bins = "mergin", env = parent.frame()) {
  dir <- withr::local_tempdir("mmbin_", .local_envir = env)
  for (b in bins) .stub_bin(fs::path(dir, b))
  as.character(fs::path_norm(normalizePath(dir)))
}

#' Silence every discovery tier so a test can isolate the one it cares about
#'
#' A development machine may have a real package venv and a real
#' `~/.local/bin/mergin`, so without this a lower-tier test would resolve
#' against them instead of its fixture.
local_no_venvs <- function(env = parent.frame()) {
  empty <- withr::local_tempdir("mmnone_", .local_envir = env)
  withr::local_options(list(mm.python_venv = NULL), .local_envir = env)
  withr::local_envvar(list(UV_TOOL_DIR = empty), .local_envir = env)
  withr::local_path(empty, action = "replace", .local_envir = env)
  testthat::local_mocked_bindings(
    .mm_pkg_python = function() as.character(fs::path(empty, "nowhere")),
    .env = env
  )
  invisible(empty)
}
