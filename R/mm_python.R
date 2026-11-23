# Python binary resolution.
#
# mm shells out to Python console scripts (`mergin`) and
# to a Python interpreter that can `import mergin`/`pygeodiff`. Those used to
# be looked up in one hardcoded place, `inst/python/.venv/bin`, which exists
# only in a source checkout - `.Rbuildignore` (correctly) keeps a virtualenv
# out of the built package, so every Python-backed function was broken for
# anyone who installed the package normally.
#
# Resolution is per binary: a `uv tool install mergin-client` root holds
# mergin/pygeodiff/python and nothing else, and other tool roots hold other
# tools, so the interpreter is taken only from a root that also has `mergin`.

# Seams ---------------------------------------------------------------------

#' The package's shipped `python/` directory
#'
#' Holds `pyproject.toml`, `uv.lock` and `scripts/` in an installed package -
#' everything except the venv. Its own function so tests can mock it.
#' @noRd
.mm_pkg_python <- function() {
  system.file("python", package = "mm")
}

#' Root under which `uv tool install` creates one venv per tool
#' @noRd
.mm_uv_tool_dir <- function() {
  dir <- Sys.getenv("UV_TOOL_DIR")
  if (nzchar(dir)) {
    return(as.character(fs::path_expand(dir)))
  }
  as.character(fs::path_expand("~/.local/share/uv/tools"))
}

# Venv identification -------------------------------------------------------

#' Is this directory a Python virtual environment?
#'
#' `pyvenv.cfg` beside `bin/` is the marker (PEP 405). Deliberately does NOT
#' resolve symlinks: a venv's own `python` is a symlink *out* of the venv to
#' the base interpreter, so identifying a venv by the real path of a binary
#' inside it lands on the wrong directory - one where `import mergin` fails.
#' @noRd
.mm_is_venv <- function(dir) {
  length(dir) == 1L && !is.na(dir) && nzchar(dir) &&
    fs::dir_exists(fs::path(dir, "bin")) &&
    fs::file_exists(fs::path(dir, "pyvenv.cfg"))
}

#' Candidate venv roots, highest precedence first
#'
#' Option first: an explicit setting has to beat a stale checkout venv. Then
#' the package venv, then every `uv tool install` root. The uv tier matters
#' because `Sys.which()` cannot see `~/.local/bin` in a GUI R session -
#' RStudio.app inherits launchd's PATH, not the login shell's.
#' @noRd
.mm_venv_dirs <- function() {
  dirs <- character(0)

  opt <- getOption("mm.python_venv")
  if (!is.null(opt)) {
    # nzchar() accepts numbers and lists, so a type check has to come first -
    # otherwise fs::path_expand() raises "argument is not a character vector"
    # from somewhere deep inside a mergin call, naming nothing useful.
    usable <- is.character(opt) && length(opt) == 1L && !is.na(opt) &&
      nzchar(opt) && .mm_is_venv(fs::path_expand(opt))
    if (usable) {
      dirs <- c(dirs, as.character(fs::path_expand(opt)))
    } else {
      cli::cli_warn(c(
        "{.code mm.python_venv} is not a usable Python venv.",
        i = "Expected one path to a directory holding {.file pyvenv.cfg} and
             {.file bin/}.",
        i = "Ignoring it and looking elsewhere."
      ))
    }
  }

  pkg <- .mm_pkg_python()
  # system.file() returns "" when the package is not installed; file.path()
  # would turn that into the absolute path "/.venv".
  if (length(pkg) == 1L && nzchar(pkg)) {
    pkg_venv <- as.character(fs::path(pkg, ".venv"))
    if (.mm_is_venv(pkg_venv)) dirs <- c(dirs, pkg_venv)
  }

  # Failing to enumerate this tier must degrade to "no candidates", never
  # abort resolution: fs::dir_exists() is TRUE for an unreadable directory and
  # fs::dir_ls() then throws EACCES, which would take down every Python-backed
  # function even when a lower tier would have resolved the binary fine.
  # "symlink" is included because fs types an entry by itself, not its target,
  # so a relocated tool root would otherwise be invisible - .mm_is_venv() does
  # the real validation either way.
  cand <- tryCatch(
    as.character(fs::dir_ls(.mm_uv_tool_dir(),
                            type = c("directory", "symlink"))),
    error = function(e) character(0)
  )
  dirs <- c(dirs, cand[vapply(cand, .mm_is_venv, logical(1))])

  unique(dirs)
}

# Binary resolution ---------------------------------------------------------

# The uv package that provides each console script, so a failure can name an
# install command that actually runs.
.mm_py_pkgs <- c(
  mergin = "mergin-client",
  python = "mergin-client"
)

#' Resolve a Python-provided binary
#'
#' @param name Binary name, e.g. `"mergin"`, `"python"`.
#' @param required Error when nothing resolves. `FALSE` returns `NULL`, for
#'   callers where the tool is only needed by some inputs.
#' @return Absolute path, or `NULL` when `required = FALSE` and nothing
#'   resolved. Symlinks are left unresolved - see `.mm_is_venv()`.
#' @noRd
.mm_python_bin <- function(name, required = TRUE) {
  chk::chk_string(name)
  chk::chk_flag(required)

  # The interpreter is only useful if it can `import mergin`/`pygeodiff`, so
  # it is taken from the venv that provides the mergin CLI - never from the
  # first venv that merely happens to contain a `bin/python`. Every uv tool
  # gets its own root, and they are searched in directory order: `another-tool`
  # sorts first and its python cannot import mergin.
  # `python3` and `python3.12` are the same request as `python` - the guard
  # matches all of them so a caller reaching for the versioned name cannot
  # quietly get a PATH interpreter instead.
  if (grepl("^python[0-9.]*$", name)) {
    for (dir in .mm_venv_dirs()) {
      candidate <- fs::path(dir, "bin", name)
      if (fs::file_exists(fs::path(dir, "bin", "mergin")) &&
            fs::file_exists(candidate)) {
        return(as.character(candidate))
      }
    }
    # No PATH fallback either. A system interpreter has neither mergin nor
    # pygeodiff, so the failure would surface much later as a JSON parse
    # error inside mm_resolve_version() rather than as a missing
    # dependency. Console scripts are safe on PATH - they fail loudly at once.
    if (!required) {
      return(NULL)
    }
    stop(paste(.mm_python_missing(name), collapse = "\n"), call. = FALSE)
  }

  for (dir in .mm_venv_dirs()) {
    candidate <- fs::path(dir, "bin", name)
    if (fs::file_exists(candidate)) {
      return(as.character(candidate))
    }
  }

  found <- unname(Sys.which(name))
  if (nzchar(found)) {
    return(found)
  }

  if (!required) {
    return(NULL)
  }
  stop(paste(.mm_python_missing(name), collapse = "\n"), call. = FALSE)
}

#' Failure message naming commands the user can actually run
#' @noRd
.mm_python_missing <- function(name) {
  # Every spelling of the interpreter maps to the same lookup key, so a
  # request for `python3` does not suggest `uv tool install python3` - a
  # command that would install no mergin and no pygeodiff.
  key <- if (grepl("^python[0-9.]*$", name)) "python" else name
  pkg <- if (key %in% names(.mm_py_pkgs)) .mm_py_pkgs[[key]] else key
  py_dir <- .mm_pkg_python()

  msg <- c(
    paste0("Python tool not found: ", name),
    "Install it any of these ways:",
    paste0("  uv tool install ", pkg)
  )
  if (length(py_dir) == 1L && nzchar(py_dir)) {
    msg <- c(msg, paste0("  uv sync --project ", py_dir,
                         "  (wiped by the next reinstall of mm)"))
  }
  c(msg, "  options(mm.python_venv = \"/path/to/an/existing/.venv\")")
}

#' Which tier provided a resolved binary
#'
#' Diagnostic only. Worth surfacing because the common report is "it works in
#' the terminal but not in RStudio", where the difference is that
#' `Sys.which()` cannot see `~/.local/bin` under launchd's PATH.
#' @noRd
.mm_python_source <- function(bin) {
  if (is.null(bin) || length(bin) != 1L || is.na(bin) || !nzchar(bin)) {
    return("unresolved")
  }
  root <- as.character(fs::path_dir(fs::path_dir(bin)))

  opt <- getOption("mm.python_venv")
  if (is.character(opt) && length(opt) == 1L && !is.na(opt) && nzchar(opt) &&
        identical(root, as.character(fs::path_expand(opt)))) {
    return("the mm.python_venv option")
  }

  pkg <- .mm_pkg_python()
  if (length(pkg) == 1L && nzchar(pkg) &&
        identical(root, as.character(fs::path(pkg, ".venv")))) {
    return("the package venv")
  }

  if (identical(as.character(fs::path_dir(root)), .mm_uv_tool_dir())) {
    return(paste0("uv tool '", fs::path_file(root), "'"))
  }

  "PATH"
}

#' Report which tier a resolved binary came from
#'
#' Takes the label as an argument so the cli interpolation stays the safe
#' `{glue}` form - a value containing a brace is substituted, not re-parsed.
#' @noRd
.mm_alert_source <- function(source) {
  cli::cli_alert_info("  from {source}")
}
