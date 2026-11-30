#' Locate the Mergin CLI
#'
#' Resolved through `.mm_python_bin()`, so a `uv tool install mergin-client`
#' or a CLI on PATH works as well as the package venv - which an installed
#' package does not have, since `inst/python/.venv` is `.Rbuildignore`d.
#'
#' @return Character path to the mergin CLI binary.
#' @keywords internal
mm_bin <- function() {
  .mm_python_bin("mergin")
}

#' Check Mergin Authentication
#'
#' Verifies that Mergin credentials are available via environment variables.
#' The mergin CLI reads these natively. Errors with actionable message if no
#' auth is configured.
#'
#' @return Invisible TRUE if auth is available. Errors otherwise.
#' @keywords internal
mm_check_auth <- function() {
  has_user_pass <- nzchar(Sys.getenv("MERGIN_USERNAME")) &&
    nzchar(Sys.getenv("MERGIN_PASSWORD"))
  has_token <- nzchar(Sys.getenv("MERGIN_AUTH"))

  if (!has_user_pass && !has_token) {
    stop(
      "Mergin authentication not configured. Set one of:\n",
      "  - MERGIN_USERNAME and MERGIN_PASSWORD environment variables, or\n",
      "  - MERGIN_AUTH (bearer token from `mergin login`)",
      call. = FALSE
    )
  }
  invisible(TRUE)
}

#' Create a Mergin Maps Project
#'
#' Push a local project directory to Mergin Maps as a new project. Wraps
#' `mergin create` from the mergin-client CLI (see `mm_bin()`).
#'
#' Authentication must be set up before calling this function. The mergin CLI
#' reads credentials from environment variables: either `MERGIN_USERNAME` +
#' `MERGIN_PASSWORD`, or `MERGIN_AUTH` (bearer token). Run `mergin login` to
#' obtain a token if needed.
#'
#' @param name Character. Full Mergin project name as `namespace/project`
#'   (e.g., `"acme/creek_2026"`).
#' @param path Character. Path to the local project directory to upload.
#'
#' @return Invisible character - the name of the created Mergin project.
#'
#' @examples
#' \dontrun{
#' mm_create("acme/creek_2026",
#'                   "~/projects/creek_2026")
#' }
#' @export
mm_create <- function(name, path) {
  chk::chk_string(name)
  chk::chk_string(path)
  if (!grepl("/", name, fixed = TRUE)) {
    stop("name must be in the form 'namespace/project', got: ", name,
         call. = FALSE)
  }
  path <- fs::path_expand(path)
  if (!fs::dir_exists(path)) {
    stop("Project directory does not exist: ", path, call. = FALSE)
  }
  if (fs::dir_exists(fs::path(path, ".mergin"))) {
    stop("Directory already contains a .mergin/ - already a Mergin project. ",
         "Use mm_push()/mm_sync() to update it.",
         call. = FALSE)
  }

  mm_check_auth()
  mergin_bin <- mm_bin()

  cli::cli_alert_info("Creating Mergin project: {name}")
  result <- mm_run(
    mergin_bin, c("create", name, "--from-dir", path),
    what = "mm_create(): mergin create", merge = TRUE
  )

  mm_create_check(path = path, output = result, name = name)

  cli::cli_alert_success("Mergin project created: {name}")
  invisible(name)
}

#' Verify a `mergin create` actually took effect
#'
#' The mergin CLI returns exit 0 in some failure modes (e.g. namespace exists
#' but isn't a writable workspace) without creating the project on the server
#' or the local `.mergin/` scaffold. This helper raises if either signal of a
#' real success is missing. Pulled out as its own function so it can be tested
#' without mocking `system2()`.
#'
#' @param path Project directory passed to `mergin create --from-dir`.
#' @param output Character vector - captured stdout/stderr from `system2()`.
#' @param name `namespace/project` passed to `mergin create`.
#' @return Invisible TRUE on pass; raises on fail.
#' @keywords internal
mm_create_check <- function(path, output, name) {
  # Match only "Created project <name>" - the path-echo portion of the CLI's
  # success line varies (macOS /tmp -> /private/tmp symlinks, future wording
  # changes). The .mergin/ scaffold check is the load-bearing signal.
  expected <- paste0("Created project ", name)
  output_str <- paste(output, collapse = "\n")
  saw_success_line <- any(grepl(expected, output, fixed = TRUE))
  saw_local_scaffold <- fs::dir_exists(fs::path(path, ".mergin"))

  if (!saw_success_line || !saw_local_scaffold) {
    stop(
      "mm_create() exited 0 but the create did not take effect.\n",
      "  Success line in output: ", saw_success_line, "\n",
      "  Local .mergin/ scaffold present: ", saw_local_scaffold, "\n",
      "Common cause: the namespace exists as a Mergin user account but ",
      "is not a writable workspace.\n",
      "Captured CLI output:\n", output_str,
      call. = FALSE
    )
  }
  invisible(TRUE)
}

#' Remove a Mergin Maps Project
#'
#' Permanently delete a project from the Mergin Maps server. Wraps
#' `mergin remove` from the mergin-client CLI (see `mm_bin()`).
#'
#' This is destructive - the project and all its data are removed from the
#' server with no recovery. The local project directory is not touched.
#'
#' The CLI exits 0 when a removal fails (a missing project answers
#' `HTTP Error: 404`), so the removal is checked: the CLI must print
#' `Remote project removed` and no failure line, and [mm_list()] for the
#' project's namespace must no longer list it. A listing that cannot be read
#' is an error saying the removal is unverified.
#'
#' To prevent accidental deletion, you must explicitly pass `confirm = TRUE`.
#'
#' @param name Character. Full Mergin project name as `namespace/project`.
#' @param confirm Logical. Must be `TRUE` to actually delete the project.
#'   Default is `FALSE`, which errors with a reminder.
#'
#' @return Invisible character - the name of the removed Mergin project.
#'
#' @examples
#' \dontrun{
#' mm_remove("acme/test_project", confirm = TRUE)
#' }
#' @export
mm_remove <- function(name, confirm = FALSE) {
  chk::chk_string(name)
  chk::chk_flag(confirm)
  if (!grepl("^[^/]+/[^/]+$", name)) {
    stop("name must be in the form 'namespace/project', got: ", name,
         call. = FALSE)
  }
  if (!isTRUE(confirm)) {
    stop(
      "mm_remove() permanently deletes the project from the Mergin server.\n",
      "Pass confirm = TRUE to proceed: mm_remove('", name, "', confirm = TRUE)",
      call. = FALSE
    )
  }

  mm_check_auth()
  mergin_bin <- mm_bin()

  cli::cli_alert_info("Removing Mergin project: {name}")
  result <- mm_run(mergin_bin, c("remove", name),
                   what = "mm_remove(): mergin remove", merge = TRUE)
  shown <- mm_cli_tail(result)
  if (!any(trimws(result) == "Remote project removed") ||
        any(grepl(.mm_failure_re, result, ignore.case = TRUE))) {
    stop("mm_remove(): mergin remove did not remove ", name, ".", shown,
         call. = FALSE)
  }
  # A project scheduled for deletion drops out of the listing at once
  # (measured 2026-11-29), which is what makes the listing a verdict.
  listed <- tryCatch(mm_list(sub("/.*$", "", name))$project,
                     error = function(e) e)
  if (inherits(listed, "error")) {
    stop("mm_remove(): mergin remove reported ", name, " removed, but the ",
         "removal could not be verified: ", conditionMessage(listed), shown,
         call. = FALSE)
  }
  if (name %in% listed) {
    stop("mm_remove(): ", name, " is still listed after mergin remove.",
         shown, call. = FALSE)
  }

  cli::cli_alert_success("Mergin project removed: {name}")
  invisible(name)
}

#' Show the Sync Status of a Mergin Project
#'
#' Display pending local and server changes for a Mergin project directory.
#' Wraps `mergin status` from the mergin-client CLI. Run before [mm_sync()]
#' to preview what will be uploaded.
#'
#' The CLI exits 0 when it cannot compute a status (a failed login, an
#' invalid project directory, a server error), printing the failure in place
#' of the report. So the report must carry its `### Server changes:` and
#' `### Local changes:` headings, with no failure line above them; anything
#' else is an error carrying the CLI output.
#'
#' Note: a segfault on `mergin status` is a known issue after schema changes
#' (e.g., adding columns to a gpkg). If status segfaults, just call
#' [mm_pull()] then [mm_push()] directly.
#'
#' @param path Character. Path to the local Mergin project directory.
#'
#' @return Invisible character vector - the captured status output, line by line.
#'
#' @examples
#' \dontrun{
#' mm_status("~/projects/river_survey")
#' }
#' @export
mm_status <- function(path) {
  chk::chk_string(path)
  path <- fs::path_expand(path)
  if (!fs::dir_exists(path)) {
    stop("Project directory does not exist: ", path, call. = FALSE)
  }
  if (!fs::dir_exists(fs::path(path, ".mergin"))) {
    stop("Not a Mergin project (no .mergin directory): ", path, call. = FALSE)
  }

  mm_check_auth()
  mergin_bin <- mm_bin()

  cli::cli_alert_info("Mergin status: {path}")
  result <- mm_run(mergin_bin, "status", dir = path, merge = TRUE,
                   what = "mm_status(): mergin status", error = FALSE)
  status <- attr(result, "status")
  # A report the client computed always carries both headings. A failure line
  # counts only above the first: below it the lines are file paths.
  first <- which(grepl("^### Server changes:", result))[1]
  headings <- !is.na(first) && any(grepl("^### Local changes:", result))
  above <- if (headings) result[seq_len(first - 1L)] else result
  if (status != 0L || !headings ||
        any(grepl(.mm_failure_re, above, ignore.case = TRUE))) {
    stop("mm_status(): mergin status did not report",
         if (status != 0L) paste0(" (exit ", status, ")"), ".",
         mm_cli_tail(result), call. = FALSE)
  }

  cat(result, sep = "\n")
  invisible(as.character(result))
}

#' Pull Server Changes for a Mergin Project
#'
#' Fetch updates from the Mergin Maps server for a local project. Wraps
#' `mergin pull` from the mergin-client CLI. Always run before
#' [mm_push()] to avoid conflicts.
#'
#' The CLI exits 0 when a pull fails, so the outcome is checked rather than
#' read from the exit code. The server's version is read before the call, by
#' the project's id as the client's own pull asks (a server that cannot be
#' asked, or is behind the local copy, stops the pull before it starts), and
#' after it:
#' * the CLI printed `Done` or `Project is up to date`, and no failure line;
#' * the client logged no failure for this call, and logged the pull finished
#'   at the new local version when the version moved;
#' * the local version is at least that server version;
#' * the client did not leave the project in its unfinished pull state (a
#'   GeoPackage held open while a pull had to write a conflicted copy). That
#'   pull still prints `Done` and moves the local version.
#'
#' Any failure, including a non-zero exit, is an error carrying the CLI output
#' and the client log lines this call wrote.
#'
#' @param path Character. Path to the local Mergin project directory.
#'
#' @return Invisible character vector - the captured pull output.
#'
#' @examples
#' \dontrun{
#' mm_pull("~/projects/river_survey")
#' }
#' @export
mm_pull <- function(path) {
  chk::chk_string(path)
  path <- fs::path_expand(path)
  if (!fs::dir_exists(path)) {
    stop("Project directory does not exist: ", path, call. = FALSE)
  }
  if (!fs::dir_exists(fs::path(path, ".mergin"))) {
    stop("Not a Mergin project (no .mergin directory): ", path,
         "\nUse mm_download() for a first copy.", call. = FALSE)
  }

  mm_check_auth()
  mergin_bin <- mm_bin()

  pre_local <- mm_local_version(path)
  pre_num <- mm_version_num(pre_local)
  # Asked by the project's id, as the client's own pull asks, so a project
  # renamed on the server is found and the pull can repair the local name.
  server <- tryCatch(
    mm_py_json(c("server-version", "--path", path),
               paste("the server's version of", path)),
    error = function(e) e
  )
  server_num <- if (inherits(server, "error")) NA_integer_ else
    mm_version_num(as.character(server$version %||% NA_character_))
  if (is.na(server_num)) {
    stop("mm_pull(): the server's version of the project could not be read, ",
         "so nothing was pulled.",
         if (inherits(server, "error")) paste0("\n", conditionMessage(server)),
         call. = FALSE)
  }
  server_version <- paste0("v", server_num)
  if (!is.na(pre_num) && server_num < pre_num) {
    stop("mm_pull(): the server is at ", server_version, ", behind the local ",
         pre_local, ": the project was replaced on the server or the local ",
         ".mergin/ is stale. Nothing was pulled.", call. = FALSE)
  }
  log_path <- fs::path(path, ".mergin", "client-log.txt")
  n_log_pre <- mm_log_length(log_path)

  cli::cli_alert_info("Pulling Mergin changes: {path}")
  result <- mm_run(mergin_bin, "pull", dir = path, merge = TRUE,
                   what = "mm_pull(): mergin pull", error = FALSE)
  status <- attr(result, "status")
  log_new <- mm_log_slice(log_path, n_log_pre)
  shown <- mm_cli_tail(result, log_new)

  # A bad MERGIN_AUTH prints "Detail: Auth token error" and exits 0, a line
  # no failure pattern names; so the CLI's own success line is required.
  done <- any(grepl("(^|\\s)Done$|^Project is up to date$", trimws(result)))
  if (status != 0L || !done ||
        any(grepl(paste0(.mm_failure_re, "|pull cancelled"), c(result, log_new),
                  ignore.case = TRUE))) {
    stop("mm_pull(): mergin pull did not complete",
         if (status != 0L) paste0(" (exit ", status, ")"), ".", shown,
         call. = FALSE)
  }
  if (fs::dir_exists(fs::path(path, ".mergin", "unfinished_pull")) ||
        any(grepl("project left in the unfinished pull state", log_new,
                  fixed = TRUE))) {
    stop("mm_pull(): the client left the project in its unfinished pull ",
         "state: the pull could not write a conflicted copy, usually because ",
         "a GeoPackage was open. Close QGIS (or whatever holds the project's ",
         "files) and pull again; the client's next pull resolves it and keeps ",
         "your local edits as a conflicted copy. Do not take a fresh copy: it ",
         "would drop unpushed edits.", shown, call. = FALSE)
  }
  post_local <- mm_local_version(path)
  post_num <- mm_version_num(post_local)
  if (is.na(post_num) || post_num < server_num) {
    stop("mm_pull(): the local copy is at ", post_local, " but the server was ",
         "at ", server_version, " before the pull; the pull did not take ",
         "effect.", shown, call. = FALSE)
  }
  # The client writes mergin.json after applying a pull and logs "pull
  # finished" last, so a moved version with no such line is unfinished.
  if ((is.na(pre_num) || post_num > pre_num) &&
        !post_local %in% mm_log_versions(log_new,
                                         "pull finished -- at version (v\\d+)")) {
    stop("mm_pull(): the local metadata moved to ", post_local, " but the ",
         "client logged no finished pull for it, so .mergin/ may hold stale ",
         "base files. Take a fresh copy with mm_download().", shown,
         call. = FALSE)
  }

  cli::cli_alert_success("Pulled: {path} (version {post_local})")
  invisible(as.character(result))
}

#' The tail of a CLI call's output and of the client log lines it wrote
#'
#' @param result Character. CLI output.
#' @param log_new Character. Client-log lines this call wrote.
#' @return Character scalar to append to an error message.
#' @keywords internal
#' @noRd
mm_cli_tail <- function(result, log_new = character(0)) {
  paste0("\nCLI output:\n", paste(utils::tail(result, 20), collapse = "\n"),
         if (length(log_new)) {
           paste0("\nClient log (this call):\n",
                  paste(utils::tail(log_new, 20), collapse = "\n"))
         })
}

#' Download a Mergin Project for the First Time
#'
#' Make the first local copy of a Mergin Maps project. Wraps `mergin download`
#' from the mergin-client CLI (see `mm_bin()`). [mm_pull()]
#' updates a copy that already exists; this makes the one it updates.
#'
#' The download is pinned to one version: `version` if given, otherwise the
#' one the server reports when the call starts, so a project that receives
#' field data while it downloads still yields a copy of one definite version.
#' The next [mm_pull()] brings the copy up to the current HEAD.
#'
#' The CLI exits 0 when a download fails - it catches its own errors and prints
#' them - so the exit status is not the verdict. The copy is checked instead,
#' with no further server call: `.mergin/mergin.json` must exist and carry the
#' pinned version (the CLI writes it last), and every file it lists must be on
#' disk at its listed size. A `.gpkg`/`.sqlite` is checked for presence only:
#' upstream size-checks those itself when the version is still the latest, and
#' skips them otherwise because the server may rebuild an older one on demand.
#'
#' `path` must not exist, not even as an empty directory. The CLI downloads
#' into a private staging directory this call creates beside `path` (mode
#' 0700, claimed atomically), and the verified copy is renamed to `path`. A
#' failed download is removed, because the CLI leaves its partial directory
#' behind; only the staging directory this call created is ever deleted, and
#' never through a symlink. An interrupt (Esc, Ctrl-C) deletes nothing, since
#' the CLI may still be writing. A non-zero exit with a complete copy keeps the
#' copy and warns. If `path` appears while the download runs, the verified copy
#' is left in the staging directory and the error names it.
#'
#' Nothing is printed while the CLI runs, which for a large project is minutes.
#' Chunks are staged in the system temp directory, so the transfer needs about
#' the project's size free there as well as at `path`.
#'
#' Authentication is the same as [mm_create()]: `MERGIN_USERNAME` +
#' `MERGIN_PASSWORD`, or `MERGIN_AUTH`.
#'
#' @param project Character. Full Mergin project name as `namespace/project`
#'   (e.g., `"acme/demo"`).
#' @param path Character. Directory to download into. Must not exist yet.
#' @param version Character. `"vN"` to download the project as it stood at
#'   that version, or `NULL` (default) for the current HEAD. A version the
#'   project does not have is refused before anything is downloaded.
#'
#' @return Invisible character - `path`, absolute.
#'
#' @examples
#' \dontrun{
#' mm_download("acme/demo", "~/projects/demo")
#'
#' # The project as it stood at a pinned version
#' mm_download("acme/demo", "~/projects/demo_v10",
#'                     version = "v10")
#'
#' # Later updates go through pull
#' mm_pull("~/projects/demo")
#' }
#' @family mergin
#' @export
mm_download <- function(project, path, version = NULL) {
  chk::chk_string(project)
  chk::chk_string(path)
  if (!grepl("/", project, fixed = TRUE)) {
    stop("project must be in the form 'namespace/project', got: ", project,
         call. = FALSE)
  }
  # "" in particular: the client tests `if version:`, so it would silently
  # become HEAD wearing the caller's label.
  mm_chk_version(version, allow_null = TRUE)
  # An empty path would otherwise resolve to the working directory.
  if (!nzchar(trimws(path))) {
    stop("path must not be empty.", call. = FALSE)
  }
  path <- fs::path_abs(fs::path_expand(path))
  # Before auth or the server: the CLI refuses an existing directory (an empty
  # one too) and exits 0 when it does.
  if (fs::file_exists(path) || fs::link_exists(path)) {
    stop("Path already exists: ", path, "\n",
         "mergin download writes only into a directory that does not exist ",
         "yet. Use mm_pull() to update an existing copy.",
         call. = FALSE)
  }

  mm_check_auth()
  mergin_bin <- mm_bin()
  # One call that fails fast on a wrong name, no access or a version the
  # project does not have, before any transfer, and gives the version the
  # download is pinned to - as the server spells it (v018 comes back v18).
  pre <- mm_files(project, version = version)
  version <- attr(pre, "version")
  if (length(version) != 1L || is.na(version) ||
        !grepl("^v[0-9]+$", version)) {
    stop("The server reported no usable version for ", project, " (got ",
         format(version), "); nothing was downloaded.", call. = FALSE)
  }
  size_mb <- round(sum(pre$size, na.rm = TRUE) / 1024^2, 1)

  cli::cli_alert_info(
    "Downloading {project} {version} ({size_mb} MB) to {path}"
  )
  # Ownership is claimed, not inferred. dir.create() fails if the name exists,
  # so a TRUE is proof this call made `reserve`; mode 0700 means no other user
  # can put anything inside it. The CLI downloads into `reserve`, and only
  # `reserve` is ever deleted. Beside `path`, so the final rename never crosses
  # a filesystem.
  fs::dir_create(fs::path_dir(path))
  reserve <- fs::file_temp(
    pattern = paste0(fs::path_file(path), ".mm-download-"),
    tmp_dir = fs::path_dir(path)
  )
  if (!suppressWarnings(dir.create(reserve, mode = "0700"))) {
    stop("Could not create a staging directory at ", reserve,
         "; nothing was downloaded.", call. = FALSE)
  }
  staging <- fs::path(reserve, fs::path_file(path))
  result <- character()
  exit_code <- NULL
  interrupted <- FALSE
  tryCatch({
    # system2() warns on a non-zero exit; the status is reported below.
    result <- suppressWarnings(system2(
      mergin_bin,
      args = c("download", shQuote(project), shQuote(staging),
               "--version", version),
      stdout = TRUE,
      stderr = TRUE
    ))
    exit_code <- attr(result, "status")
    # Run whatever the exit status: mergin.json is written only after every
    # file is in place, so the disk is the verdict in both directions.
    mm_download_check(staging, result, project, version)
  }, interrupt = function(cnd) {
    # Raised after tryCatch() returns: tryCatch() nests its handlers with the
    # last one outermost, so a stop() here would reach the error handler and
    # delete what the CLI may still be writing.
    interrupted <<- TRUE
  }, error = function(e) {
    msg <- conditionMessage(e)
    if (!is.null(exit_code) && exit_code != 0) {
      msg <- paste0("mergin download exited ", exit_code, ". ", msg)
    }
    mm_download_discard(reserve, staging, msg)
  })
  if (interrupted) {
    stop("Download of ", project, " interrupted. The partial download at ",
         staging, " was left in place, because the mergin process may still ",
         "be writing to it. Remove ", reserve, " once it has stopped.",
         call. = FALSE)
  }

  # Verified complete. base::file.rename() is rename(2): it fails rather than
  # moving the copy INTO a directory or symlink that appeared at `path` while
  # it downloaded, which fs::file_move() would do. Either way the copy stays.
  if (fs::file_exists(path) || fs::link_exists(path) ||
        !suppressWarnings(file.rename(staging, path))) {
    stop(path, " appeared while ", project, " was downloading, or could not ",
         "be written. The verified copy was left at ", staging, ".",
         call. = FALSE)
  }
  # Empty now; a leftover empty directory is harmless.
  if (!fs::link_exists(reserve)) {
    try(fs::dir_delete(reserve), silent = TRUE)
  }

  if (!is.null(exit_code) && exit_code != 0) {
    warning("mergin download exited ", exit_code, ", but the copy of ",
            project, " ", version, " at ", path, " is complete on disk and ",
            "was kept. CLI output:\n",
            paste(utils::tail(result, 20), collapse = "\n"), call. = FALSE)
  }
  cli::cli_alert_success("Downloaded {project} {version} to {path}")
  invisible(path)
}

#' Discard a failed first download, then raise
#'
#' `reserve` is the private directory [mm_download()] created
#' (`dir.create()` returned TRUE, mode 0700) and gave the CLI to download into,
#' so everything in it is the failed download's. It is never deleted through a
#' symlink. The tail of the CLI's own log is kept in the error, because the CLI
#' prints only a one-line `Error:` and the detail is in the file being removed.
#'
#' @param reserve The private directory this call created.
#' @param staging The download directory inside it.
#' @param msg Character - the failure being reported.
#' @return Never returns; raises.
#' @keywords internal
mm_download_discard <- function(reserve, staging, msg) {
  if (fs::link_exists(reserve) || !fs::dir_exists(reserve)) {
    stop(msg, "\n", reserve, " is no longer the directory this call created ",
         "and was left alone.", call. = FALSE)
  }
  log_path <- fs::path(staging, ".mergin", "client-log.txt")
  log_tail <- if (!fs::link_exists(staging) && fs::file_exists(log_path)) {
    tryCatch(utils::tail(readLines(log_path, warn = FALSE), 20),
             error = function(e) character())
  } else {
    character()
  }
  removed <- tryCatch({
    fs::dir_delete(reserve)
    TRUE
  }, error = function(e) conditionMessage(e))
  stop(msg,
       if (length(log_tail)) {
         paste0("\nClient log tail:\n", paste(log_tail, collapse = "\n"))
       },
       if (isTRUE(removed)) {
         paste0("\nThe partial download at ", reserve, " was removed.")
       } else {
         paste0("\nThe partial download at ", reserve,
                " could NOT be removed (", removed, "). Remove it.")
       },
       call. = FALSE)
}

#' Verify a `mergin download` actually produced a complete copy
#'
#' Reads only the disk. `.mergin/mergin.json` is the server's own listing for
#' the version downloaded, written by the CLI as its last step, so checking
#' against it needs no server call - and a check that cannot fail on a network
#' blip is one whose failure can safely discard the copy.
#'
#' Size is compared for every file except a `.gpkg`/`.sqlite`. Upstream
#' size-checks those itself when the downloaded version is still the latest,
#' and skips them otherwise because the server may rebuild an older one on
#' demand - so a mismatch here would not be evidence of a bad transfer.
#'
#' Pulled out of [mm_download()] so it can be tested without the CLI,
#' like `mm_create_check()`.
#'
#' @param path Directory the download wrote to.
#' @param output Character vector - captured stdout/stderr from `system2()`.
#' @param project `namespace/project`.
#' @param version The version the download was pinned to, e.g. `"v5"`.
#' @return Invisible character - `version`. Raises otherwise.
#' @keywords internal
mm_download_check <- function(path, output, project, version) {
  output_tail <- paste(utils::tail(output, 20), collapse = "\n")
  meta_path <- fs::path(path, ".mergin", "mergin.json")

  # .mergin/ exists from the first second of a download; mergin.json is
  # written last, by the finalize step.
  local <- mm_local_version(path)
  if (is.na(local)) {
    stop("mm_download() did not complete: no version in ",
         meta_path, ".\n",
         "The mergin CLI exits 0 when a download fails. CLI output:\n",
         output_tail, call. = FALSE)
  }
  if (!identical(mm_version_num(local),
                 mm_version_num(version))) {
    stop("Downloaded copy is at ", local, " but the download was pinned to ",
         version, ".\nCLI output:\n", output_tail, call. = FALSE)
  }

  files <- tryCatch(
    jsonlite::fromJSON(meta_path, simplifyVector = FALSE)$files,
    error = function(e) NULL
  )
  if (!is.list(files)) {
    stop("mm_download() could not read the file list in ", meta_path,
         ".\nCLI output:\n", output_tail, call. = FALSE)
  }
  field <- function(key, as, empty) {
    vapply(files, function(f) {
      v <- f[[key]]
      if (is.null(v) || length(v) != 1L) empty else as(v)
    }, empty)
  }
  rel <- field("path", as.character, NA_character_)
  listed <- field("size", as.numeric, NA_real_)
  on_disk <- fs::path(path, rel)
  present <- !is.na(rel) & fs::file_exists(on_disk)
  size <- rep(NA_real_, length(on_disk))
  size[present] <- as.numeric(fs::file_size(on_disk[present]))
  versioned <- grepl("\\.(gpkg|sqlite)$", rel, ignore.case = TRUE)
  wrong <- present & !versioned & !is.na(listed) & size != listed

  if (any(!present) || any(wrong)) {
    show <- function(x) paste0("  ", utils::head(x, 10), collapse = "\n")
    stop("mm_download() copy of ", project, " ", local,
         " does not match the listing in ", meta_path, ".",
         if (any(!present)) {
           paste0("\nMissing (", sum(!present), "):\n",
                  show(rel[!present]))
         },
         if (any(wrong)) {
           paste0("\nSize differs (", sum(wrong), "):\n",
                  show(sprintf("%s: %.0f bytes on disk, %.0f listed",
                               rel[wrong], size[wrong], listed[wrong])))
         },
         "\nCLI output:\n", output_tail, call. = FALSE)
  }
  invisible(local)
}

#' Push Local Changes for a Mergin Project
#'
#' Upload local changes to the Mergin Maps server as ONE version. Wraps
#' `mergin push` from the mergin-client CLI. Always [mm_pull()] first
#' to avoid conflicts, or use [mm_sync()], which pulls and pushes until
#' nothing is left.
#'
#' The client uploads at most 100 added and updated files per version. When
#' more are pending, this pushes the first batch, returns the version that
#' landed, and raises a catchable `warning()` naming how many changes remain
#'. [mm_sync()] uploads them all.
#'
#' The CLI exits 0 when a push fails, so neither the exit code nor its output
#' is the verdict. A version is returned only when the client logged it for
#' this push, or when the server and the local metadata show it landed. Every
#' other outcome is an error carrying the output tail: a push the server
#' did not record, a version that landed while the local metadata stayed
#' behind, a local version written alongside a failure (the client writes it
#' before applying the push to its base files), a project the server no
#' longer has, or a server that cannot be asked. A CLI that crashed or was
#' killed goes through the same check.
#'
#' @param path Character. Path to the local Mergin project directory.
#'
#' @return Invisible character - the new project version (e.g., `"v123"`), or
#'   the unchanged local version when there was nothing to push. The raw push
#'   output is available as `attr(result, "output")`.
#'
#' @examples
#' \dontrun{
#' version <- mm_push("~/projects/river_survey")
#' cat("Pushed", version, "\n")
#'
#' # Inspect raw output
#' attr(version, "output")
#' }
#' @export
mm_push <- function(path) {
  chk::chk_string(path)
  path <- fs::path_expand(path)
  if (!fs::dir_exists(path)) {
    stop("Project directory does not exist: ", path, call. = FALSE)
  }
  if (!fs::dir_exists(fs::path(path, ".mergin"))) {
    stop("Not a Mergin project (no .mergin directory): ", path, call. = FALSE)
  }

  mm_check_auth()
  mergin_bin <- mm_bin()

  pre_version <- mm_local_version(path)
  # What is pending, as the client will see it. Read BEFORE the log length:
  # computing changes writes to client-log.txt, and only lines written by the
  # push itself may be parsed.
  pending <- mm_local_changes(path)
  log_path <- fs::path(path, ".mergin", "client-log.txt")
  n_log_pre <- mm_log_length(log_path)

  cli::cli_alert_info("Pushing Mergin changes: {path}")
  # error = FALSE: the CLI catches its own exceptions and exits 0, so a
  # non-zero exit is a kill or a crash (a pygeodiff segfault) - exactly when a
  # version can land with the local copy half-updated. It goes through the
  # server check like any other failure, never straight to an error.
  result <- mm_run(mergin_bin, "push", dir = path, merge = TRUE,
                           what = "mm_push(): mergin push",
                           error = FALSE)
  status <- attr(result, "status")
  output <- c(result, mm_log_slice(log_path, n_log_pre))

  # "--- push finished - new project version vXX" is written by the client
  # only after the server answered with that version. A version we already
  # had locally is a stale line, not evidence this push landed.
  version <- mm_parse_version(output, log_path = NULL)
  if (!is.na(version) && !is.na(pre_version) &&
        isTRUE(mm_version_num(version) <=
                 mm_version_num(pre_version))) {
    version <- NA_character_
  }
  if (is.na(version)) {
    version <- mm_push_verify(path, pre_version, output, pending,
                                      failed = status != 0L)
  } else if (status != 0L) {
    # The client writes "push finished" last, after applying the push to its
    # base files, so a crash after it left a complete push.
    warning("mm_push(): mergin push exited ", status, " after ",
            "logging ", version, " as pushed; the push is complete.",
            call. = FALSE)
  }

  landed <- !identical(version, pre_version)
  if (landed && pending$filtered$total > 0) {
    # The push has landed: a failure to COUNT what is left must not turn into
    # an error for a push that succeeded, which is the misreport of a landed push, by another
    # route.
    remaining <- tryCatch(
      mm_local_changes(path)$filtered$total,
      error = function(e) {
        warning("mm_push() landed ", version, " but could not count ",
                "the changes left: ", conditionMessage(e), call. = FALSE)
        0L
      }
    )
    if (remaining > 0) {
      warning("mm_push() uploaded one batch as ", version, " and ",
              remaining, " local change", if (remaining != 1) "s",
              " remain (the client sends at most 100 per version). ",
              "Run mm_sync() to upload the rest.", call. = FALSE)
    }
  }
  if (landed) {
    cli::cli_alert_success("Pushed: {path} (version {version})")
  }
  attr(version, "output") <- as.character(result)
  invisible(version)
}

#' Sync a Mergin Project
#'
#' Pull and push until nothing local is left. Wraps `mergin sync` from the
#' mergin-client CLI, which pulls, uploads one batch of at most 100 changes,
#' and repeats while changes remain, pulling between batches.
#'
#' The CLI exits 0 when a sync fails, so the outcome is verified on disk and
#' against the server rather than read from the exit code:
#' * the CLI reported `Project synced successfully` and no error line;
#' * no local changes remain, as the client counts them (an editor's `.qgs`
#'   edit, which the server will not take, does not count);
#' * the server version is at or above the local one (a phone may push just
#'   after);
#' * when this call pushed, the last version it logged is the local version,
#'   and its author on the server is the logged-in user.
#'
#' Any failure is an error carrying the CLI output and the tail of the
#' client log. A failed sync, including a CLI that crashed or was killed, is
#' checked against the server first: when a batch landed while the local
#' metadata stayed behind, or the client could not apply a version to its base
#' files, the error says not to sync again (the next sync's pull can duplicate
#' rows) and to take a fresh copy. Versions pulled between batches are
#' reported, and a conflicted
#' copy created by a pull raises a catchable `warning()`: it is a local file
#' like any other, so the sync uploaded it.
#'
#' @param path Character. Path to the local Mergin project directory.
#'
#' @return Invisible character - the local project version after the sync
#'   (the last version pushed, or the last pulled when there was nothing to
#'   push). The raw CLI output is available as `attr(result, "output")`.
#'
#' @examples
#' \dontrun{
#' mm_status("~/projects/river_survey")
#' version <- mm_sync("~/projects/river_survey")
#' cat("Synced to", version, "\n")
#' }
#' @export
mm_sync <- function(path) {
  chk::chk_string(path)
  path <- fs::path_expand(path)
  if (!fs::dir_exists(path)) {
    stop("Project directory does not exist: ", path, call. = FALSE)
  }
  if (!fs::dir_exists(fs::path(path, ".mergin"))) {
    stop("Not a Mergin project (no .mergin directory): ", path, call. = FALSE)
  }

  mm_check_auth()
  mergin_bin <- mm_bin()

  files_pre <- mm_project_files_local(path)
  pre_version <- mm_local_version(path)
  # Read before the log length, as in mm_push(): it writes to the log.
  # Needed only to diagnose a failed sync, but it has to be read before.
  pending_pre <- mm_local_changes(path)
  log_path <- fs::path(path, ".mergin", "client-log.txt")
  n_log_pre <- mm_log_length(log_path)

  cli::cli_alert_info("Syncing Mergin project: {path}")
  # error = FALSE, as in mm_push(): a non-zero exit is a crash or a
  # kill, and is diagnosed against the server like any other failure.
  result <- mm_run(mergin_bin, "sync", dir = path, merge = TRUE,
                           what = "mm_sync(): mergin sync",
                           error = FALSE)
  status <- attr(result, "status")
  log_new <- mm_log_slice(log_path, n_log_pre)
  show <- function() {
    paste0("\nCLI output:\n", paste(utils::tail(result, 20), collapse = "\n"),
           "\nClient log (this call):\n",
           paste(utils::tail(log_new, 20), collapse = "\n"))
  }

  # Error lines are read from the CLI's own output only. The log can carry a
  # "push finish failed" from an attempt the client then retried and won.
  if (status != 0L ||
        any(grepl(.mm_failure_re, result, ignore.case = TRUE)) ||
        !any(grepl("Project synced successfully", result, fixed = TRUE))) {
    stop("mm_sync(): mergin sync did not complete",
         if (status != 0L) paste0(" (exit ", status, ")"), ".",
         mm_sync_diagnose(path, pre_version, pending_pre,
                                  c(result, log_new)),
         show(), call. = FALSE)
  }

  post_local <- mm_local_version(path)
  post <- mm_local_changes(path)
  if (post$filtered$total > 0) {
    stop("mm_sync(): ", post$filtered$total, " local change",
         if (post$filtered$total != 1) "s", " remain after the sync.", show(),
         call. = FALSE)
  }

  post_num <- mm_version_num(post_local)
  project <- mm_project_name(path)
  server <- mm_server_state(project, since = max(post_num, 1L,
                                                         na.rm = TRUE))
  if (is.na(post_num) || is.na(server$num) || server$num < post_num) {
    stop("mm_sync(): the server is at ", server$version,
         " and the local metadata at ", post_local,
         "; the sync cannot be verified.", show(), call. = FALSE)
  }

  pushed <- mm_log_versions(log_new, "new project version (v\\d+)")
  if (length(pushed) > 0) {
    last <- pushed[[length(pushed)]]
    if (!identical(last, post_local)) {
      stop("mm_sync(): the last version this sync pushed is ", last,
           " but the local metadata is at ", post_local, ". Do not run the ",
           "sync again: it starts with a pull, which can rebase your own ",
           "changes onto themselves and duplicate rows. Take a fresh copy ",
           "with mm_download().", show(), call. = FALSE)
    }
    author <- server$versions$author[server$versions$version == last]
    if (!identical(author, post$user)) {
      stop("mm_sync(): ", last, " is recorded on the server as ",
           if (length(author)) author else "missing",
           ", not as the logged-in user (", post$user, ").", show(),
           call. = FALSE)
    }
  }

  pulled <- mm_log_versions(log_new,
                                    "pull finished -- at version (v\\d+)")
  if (length(pulled) > 0) {
    cli::cli_alert_info("Pulled between batches: {pulled}")
  }
  new_files <- setdiff(mm_project_files_local(path), files_pre)
  conflicts <- new_files[grepl(
    " \\(conflicted copy, [^)]+ v[0-9]+\\)| \\(edit conflict, [^)]+\\)\\.json$",
    new_files
  )]
  if (length(conflicts) > 0) {
    warning("mm_sync(): a pull created ", length(conflicts),
            " conflicted cop", if (length(conflicts) == 1) "y" else "ies",
            ", uploaded with the sync: ", paste(conflicts, collapse = ", "),
            call. = FALSE)
  }

  cli::cli_alert_success(
    "Synced: {path} (version {post_local}; {length(pushed)} batch{?es} pushed)"
  )
  version <- post_local
  attr(version, "output") <- as.character(result)
  invisible(version)
}

#' Say whether a failed sync left the copy unsafe to sync again
#'
#' The obvious next step after a failed sync is to run it again, and a sync
#' starts with a pull. When a batch reached the server but the local metadata
#' stayed behind, or the client failed to apply a pushed version to its
#' base files, that pull can rebase our own changes onto themselves and
#' duplicate rows. So the server is asked before the message is written. Never
#' raises: a diagnosis that cannot be made says so.
#'
#' @param path Character. Local project directory.
#' @param pre_version Character. Local version before the sync.
#' @param pending_pre List from [mm_local_changes()], before the sync.
#' @param lines Character. CLI output and this call's client-log lines.
#' @return Character, `""` when there is nothing to add.
#' @keywords internal
mm_sync_diagnose <- function(path, pre_version, pending_pre, lines) {
  fresh <- paste0(" Do not run the sync again: it starts with a pull, which ",
                  "can rebase your own changes onto themselves and duplicate ",
                  "rows. Take a fresh copy with mm_download().")
  tryCatch({
    pre_num <- mm_version_num(pre_version)
    post_local <- mm_local_version(path)
    post_num <- mm_version_num(post_local)
    after <- max(pre_num, post_num, na.rm = TRUE)
    if (!is.finite(after)) return("")
    project <- mm_project_name(path)
    server <- mm_server_state(project, since = max(after, 1L))
    ours <- mm_find_ours(project, server$versions, after, pending_pre)
    if (!is.null(ours)) {
      return(paste0("\nA batch landed on the server as ", ours$version,
                    " while the local metadata is at ", post_local, ".",
                    fresh, mm_ours_caveat(ours)))
    }
    # The client's own unfinished-pull state (a rebase could not write its
    # conflicted copy, usually because a GeoPackage was held open): it writes
    # the pulled - another device's - version into mergin.json and leaves
    # `.mergin/unfinished_pull/`. Nothing of ours is at risk, and the client's
    # next pull resolves it, keeping local edits as a conflicted copy; a fresh
    # copy would throw away unpushed work. So this is checked before the
    # unfinished-apply branch below, which would otherwise claim it.
    if (fs::dir_exists(fs::path(path, ".mergin", "unfinished_pull")) ||
          any(grepl("project left in the unfinished pull state", lines,
                    fixed = TRUE))) {
      return(paste0("\nThe client left the project in its unfinished pull ",
                    "state: a pull could not write a conflicted copy, usually ",
                    "because a GeoPackage was open. Close QGIS (or whatever ",
                    "holds the project's files) and sync again; the client's ",
                    "next pull resolves it and keeps your local edits as a ",
                    "conflicted copy. Do not take a fresh copy: it would drop ",
                    "unpushed edits."))
    }
    # The client writes mergin.json BEFORE it applies a push or a pull to its
    # base files, and logs "push finished"/"pull finished" only after both. So
    # a local version this call moved to, with neither line for it, is a
    # version the client did not finish applying - a crash in pygeodiff writes
    # no "Failed to apply" line, which is why the line is not enough.
    finished <- c(
      mm_log_versions(lines, "new project version (v\\d+)"),
      mm_log_versions(lines, "pull finished -- at version (v\\d+)")
    )
    if (!is.na(pre_num) && !is.na(post_num) && post_num > pre_num &&
          !post_local %in% finished) {
      mine <- mm_find_ours(project, server$versions, post_num - 1L,
                                   pending_pre)
      return(paste0("\nThe local metadata moved to ", post_local, " but the ",
                    "client did not finish applying it, so .mergin/ may hold ",
                    "stale base files",
                    if (!is.null(mine) && identical(mine$version, post_local)) {
                      paste0(" (", post_local, " is this push)")
                    }, ".", fresh))
    }
    if (any(grepl("Failed to apply push changes", lines, fixed = TRUE))) {
      return(paste0("\nThe client failed to apply a pushed version to its ",
                    "base files, so .mergin/ may be stale.", fresh))
    }
    ""
  }, error = function(e) {
    paste0("\nWhether a batch landed could not be checked (",
           conditionMessage(e), "); check the server before syncing again.")
  })
}

#' Lines the mergin client prints or logs when something failed
#'
#' Each is a string the client really writes: `Error: `, `Invalid project
#' directory` and `Cancelling` are what `cli.py` prints before exiting 0, and
#' `Unhandled exception` precedes a traceback; `push finish failed!`,
#' `push aborted` and `pull aborted` are client-log lines; the HTTP forms are what a
#' `ClientError` renders as (`HTTP Error: 404`) and the older `HTTP code`
#' wording. The literal `ClientError` appears only inside a traceback, which
#' `Unhandled exception` already covers.
#' @keywords internal
#' @noRd
.mm_failure_re <- paste(
  c("push failed", "push finish failed", "push aborted", "pull aborted",
    "HTTP code [45][0-9]{2}", "HTTP Error:? [45][0-9]{2}",
    "^Error: ", "Unhandled exception", "Invalid project directory",
    "^Cancelling", "Unable to log in", "Missing authorization data"),
  collapse = "|"
)

#' Caveat for a match that only GeoPackages support
#' @noRd
mm_ours_caveat <- function(ours) {
  if (!isTRUE(ours$unconfirmed)) return("")
  paste0("\n(", ours$version, " is by this login and changed only files ",
         "pending here, but no checksum confirms it: it changed only ",
         "GeoPackages, removals, or files listed without a checksum. If this ",
         "login also pushes from another device, check ", ours$version,
         " is not that device's before discarding this copy.)")
}

#' Pending local changes of a Mergin project, as the client counts them
#'
#' Wraps the helper's `local-changes` subcommand, which runs mergin-client's
#' own `get_push_changes()` and editor filter.
#'
#' @param path Character. Local project directory.
#' @return List: `user` (the server's username for this login), `role`,
#'   `raw` and `filtered`, each a list of `added`, `updated`, `removed` (paths)
#'   and `total`, and `checksums`, a named character of the files that will be
#'   uploaded whole (GeoPackages go up as diffs and are not listed).
#' @keywords internal
mm_local_changes <- function(path) {
  res <- mm_py_json(c("local-changes", "--path", path),
                            paste("the local changes of", path))
  side <- function(x) {
    out <- lapply(c(added = "added", updated = "updated", removed = "removed"),
                  function(k) as.character(unlist(x[[k]])))
    out$total <- as.integer(x$total %||% 0L)
    out
  }
  ck <- unlist(res$checksums)
  list(user = as.character(res$user %||% NA_character_),
       role = as.character(res$role %||% NA_character_),
       raw = side(res$raw), filtered = side(res$filtered),
       checksums = if (length(ck)) ck else stats::setNames(character(0), character(0)))
}

#' Server versions of a project from a given version on
#'
#' @param project Character. `namespace/project`.
#' @param since Integer. First version number to list.
#' @return List: `versions` (data frame of `version`, `num`, `author`),
#'   `version` (the latest, `"vN"`) and `num`.
#' @keywords internal
mm_server_state <- function(project, since = 1L) {
  rows <- mm_py_json(
    c("versions", "--project", project, "--since", as.integer(since)),
    paste("the version history of", project)
  )
  v <- vapply(rows, function(r) as.character(r$name %||% NA), character(1))
  a <- vapply(rows, function(r) as.character(r$author %||% NA), character(1))
  df <- data.frame(version = v, num = mm_version_num(v), author = a,
                   stringsAsFactors = FALSE)
  num <- if (nrow(df) && any(!is.na(df$num))) max(df$num, na.rm = TRUE) else NA_integer_
  list(versions = df, num = num,
       version = if (is.na(num)) NA_character_ else paste0("v", num))
}

#' Files a server version changed
#'
#' @param project Character. `namespace/project`.
#' @param version Character. `"vN"`.
#' @return Data frame of `path` and `checksum` (`NA` where the server gave none)
#'   for every file added, updated or removed.
#' @keywords internal
mm_version_files <- function(project, version) {
  info <- mm_py_json(
    c("changeset", "--project", project, "--version", version),
    paste("the changes of", project, version)
  )
  rows <- unlist(lapply(c("added", "updated", "removed"), function(k) {
    info$changes[[k]]
  }), recursive = FALSE)
  data.frame(
    path = vapply(rows, function(f) as.character(f$path), character(1)),
    checksum = vapply(rows, function(f) {
      if (is.null(f$checksum)) NA_character_ else as.character(f$checksum)
    }, character(1)),
    stringsAsFactors = FALSE
  )
}

#' Find a server version this login pushed from these pending changes
#'
#' A version is taken for ours when its author is this login, every path it
#' changed was pending here (a subset: one version holds at most 100 changes),
#' and every file it uploaded whole carries the checksum the file has here. The
#' last test is what separates our version from one another device pushed under
#' the same login. A version no checksum confirmed - it changed only
#' GeoPackages (uploaded as diffs), only removed files, or files the server
#' listed without a checksum - cannot be told apart that way, and says so
#' (`unconfirmed`).
#'
#' @param project Character. `namespace/project`.
#' @param versions Data frame from [mm_server_state()].
#' @param after Integer. Only versions numbered above this are considered.
#' @param pending List from [mm_local_changes()].
#' @return `NULL`, or a list of `version` (the latest match) and `unconfirmed`.
#' @keywords internal
mm_find_ours <- function(project, versions, after, pending) {
  pending_paths <- unlist(pending$filtered[c("added", "updated", "removed")])
  cand <- versions$version[!is.na(versions$num) & versions$num > after &
                             !is.na(versions$author) &
                             versions$author %in% pending$user]
  hit <- NULL
  for (v in cand) {
    f <- mm_version_files(project, v)
    if (!nrow(f) || !all(f$path %in% pending_paths)) next
    whole <- !grepl("\\.(gpkg|sqlite)$", f$path, ignore.case = TRUE)
    known <- whole & !is.na(f$checksum) & f$path %in% names(pending$checksums)
    if (any(f$checksum[known] != pending$checksums[f$path[known]])) next
    hit <- list(version = v, unconfirmed = !any(known))
  }
  hit
}

#' Client log helpers
#'
#' @param log_path Character. `.mergin/client-log.txt`.
#' @param n_pre Integer. Line count before the call.
#' @param lines Character. Log lines.
#' @param pattern Character. Regex with one capture group.
#' @name mm_log
#' @keywords internal
NULL

#' @rdname mm_log
mm_log_length <- function(log_path) {
  if (fs::file_exists(log_path)) length(readLines(log_path, warn = FALSE)) else 0L
}

#' @rdname mm_log
mm_log_slice <- function(log_path, n_pre) {
  if (!fs::file_exists(log_path)) return(character(0))
  lines <- readLines(log_path, warn = FALSE)
  if (length(lines) > n_pre) lines[(n_pre + 1L):length(lines)] else character(0)
}

#' @rdname mm_log
mm_log_versions <- function(lines, pattern) {
  m <- regmatches(lines, regexec(pattern, lines))
  hits <- vapply(m, function(x) if (length(x) >= 2) x[[2]] else NA_character_,
                 character(1))
  hits[!is.na(hits)]
}

#' Files in a local project directory, relative, without `.mergin/`
#'
#' @param path Character. Local project directory.
#' @return Character vector.
#' @keywords internal
mm_project_files_local <- function(path) {
  f <- fs::dir_ls(path, recurse = TRUE, type = "file", all = TRUE)
  rel <- as.character(fs::path_rel(f, path))
  rel[!grepl("^\\.mergin(/|$)", rel)]
}

#' Parse the new project version from mergin push output
#'
#' Looks for `"new project version vXX"` in the captured push output. If
#' not found there, falls back to scanning `client-log.txt`.
#'
#' @param push_output Character vector from `system2("mergin", "push")`.
#' @param log_path Character. Path to client-log.txt for fallback parsing,
#'   or `NULL` to skip the fallback (when `push_output` already carries the
#'   relevant log lines).
#' @return Character version string (e.g., `"v123"`), or `NA_character_`.
#' @keywords internal
mm_parse_version <- function(push_output, log_path) {
  pattern <- "new project version (v\\d+)"

  # Try push stdout first
  matches <- regmatches(push_output, regexec(pattern, push_output))
  hits <- vapply(matches, function(x) if (length(x) >= 2) x[[2]] else NA_character_,
                 character(1))
  hits <- hits[!is.na(hits)]
  if (length(hits) > 0) return(hits[[length(hits)]])

  # Fall back to client-log.txt
  if (!is.null(log_path) && file.exists(log_path)) {
    log_lines <- readLines(log_path, warn = FALSE)
    log_lines <- utils::tail(log_lines, 200)
    matches <- regmatches(log_lines, regexec(pattern, log_lines))
    hits <- vapply(matches, function(x) if (length(x) >= 2) x[[2]] else NA_character_,
                   character(1))
    hits <- hits[!is.na(hits)]
    if (length(hits) > 0) return(hits[[length(hits)]])
  }

  NA_character_
}

#' Project Name from a Local Mergin Directory
#'
#' Reads `.mergin/mergin.json` and returns the full project name as
#' `namespace/project`. Handles the three metadata formats found in the
#' wild (verified across a working set of field projects, 2026-07): a combined
#' `name = "namespace/project"`; a bare `name` plus a separate
#' `namespace` key; and the current client's bare `name` plus a
#' `workspace` object whose `name` is the namespace.
#'
#' @param path Character. Path to the local Mergin project directory.
#'
#' @return Character scalar, e.g. `"acme/river_survey"`.
#'
#' @examples
#' \dontrun{
#' mm_project_name("~/projects/river_survey")
#' }
#' @export
mm_project_name <- function(path) {
  chk::chk_string(path)
  path <- fs::path_expand(path)
  meta_path <- fs::path(path, ".mergin", "mergin.json")
  if (!fs::file_exists(meta_path)) {
    stop("Not a Mergin project (no .mergin/mergin.json): ", path,
         call. = FALSE)
  }
  meta <- jsonlite::fromJSON(meta_path)
  name <- meta$name
  if (is.null(name) || !nzchar(name)) {
    stop("No project name in ", meta_path, call. = FALSE)
  }
  if (!grepl("/", name, fixed = TRUE)) {
    namespace <- meta$namespace
    if (is.null(namespace) || !nzchar(namespace)) {
      namespace <- meta$workspace$name
    }
    if (is.null(namespace) || !nzchar(namespace)) {
      stop("Cannot resolve namespace for project '", name, "' from ",
           meta_path, " (no namespace or workspace$name key)",
           call. = FALSE)
    }
    name <- paste0(namespace, "/", name)
  }
  name
}

#' The Version a Local Copy Was Last Synced To
#'
#' The version the local directory was last synced to. `NA_character_` when
#' the metadata file is missing or unreadable.
#'
#' @param path Character. Path to the local Mergin project directory.
#' @return Character version string (e.g., `"v194"`), or `NA_character_`.
#' @examples
#' d <- fs::path(tempdir(), "demo")
#' fs::dir_create(fs::path(d, ".mergin"))
#' jsonlite::write_json(list(version = "v12"),
#'                      fs::path(d, ".mergin", "mergin.json"), auto_unbox = TRUE)
#' mm_local_version(d)
#' mm_local_version(tempdir())
#' @family mergin
#' @export
mm_local_version <- function(path) {
  meta_path <- fs::path(fs::path_expand(path), ".mergin", "mergin.json")
  version <- tryCatch(
    jsonlite::fromJSON(meta_path)$version,
    error = function(e) NULL
  )
  if (is.null(version) || length(version) != 1L || is.na(version) ||
        !nzchar(version)) {
    return(NA_character_)
  }
  as.character(version)
}

#' Numeric part of a Mergin version string
#'
#' @param version Character like `"v194"`.
#' @return Integer, or `NA_integer_` when not parseable.
#' @keywords internal
mm_version_num <- function(version) {
  suppressWarnings(as.integer(sub("^v", "", version)))
}

#' Verify a push actually created a server version
#'
#' Called when the push output carried no fresh `new project version` line.
#' The mergin CLI exits 0 in several failure modes - notably when every chunk
#' uploads but the server's finalize `POST` times out (504) and no version is
#' created - and in one success mode the log line goes missing while the
#' server has advanced. So the server is asked, and nothing here returns
#' `NA`: every outcome is a version or an error.
#'
#' Outcomes:
#' * local metadata bumped past the pre-push version, no failure line - our
#'   push landed; returns it. With a failure line (or a non-zero exit) it is
#'   an error: the client writes `mergin.json` before applying the push to its
#'   base files, so those may be stale.
#' * server above the pre-push version and one of the new versions is ours
#'   ([mm_find_ours()]: its author is this login, every path it changed
#'   was pending here, and every file it uploaded whole has the checksum it
#'   has here) while local metadata stayed behind: an error saying it landed
#'   as `vN`. A pull now could rebase our own GeoPackage diff onto itself and
#'   duplicate rows, so the remedy is a fresh copy. A match no checksum could
#'   confirm says so.
#' * server above, none ours, changes were pending - another machine pushed
#'   and ours did not land: an error.
#' * server above, nothing pending, no failure line - nothing to push; the
#'   local version is returned and the pull it needs is named.
#' * server equal, with pending changes or a failure line - no version was
#'   created: an error. Without either, a no-op: returns the version.
#' * the project is gone (HTTP 404), the server cannot be asked, the pre-push
#'   version is unknown, or the server is behind the local metadata: an error.
#'
#' @param path Character. Path to the local Mergin project directory.
#' @param pre_version Character. Local version captured before the push.
#' @param output_lines Character. Push stdout plus the client-log lines
#'   written by this push.
#' @param pending List from [mm_local_changes()], read before the push.
#' @param failed Logical. The CLI exited non-zero; counts as a failure line.
#' @return Character version string.
#' @keywords internal
mm_push_verify <- function(path, pre_version, output_lines, pending,
                                   failed = FALSE) {
  failure_marker <- isTRUE(failed) ||
    any(grepl(.mm_failure_re, output_lines, ignore.case = TRUE))
  output_tail <- paste(utils::tail(output_lines, 20), collapse = "\n")
  fail <- function(...) {
    stop(..., "\nOutput tail:\n", output_tail, call. = FALSE)
  }

  post_local <- mm_local_version(path)
  pre_num <- mm_version_num(pre_version)
  post_num <- mm_version_num(post_local)
  if (!is.na(pre_num) && !is.na(post_num) && post_num > pre_num) {
    # The client writes the new version into mergin.json BEFORE it applies the
    # push to its local base files (mergin-client 0.14.2,
    # `push_project_finalize()`), and an apply failure prints `Error:` after it.
    if (failure_marker) {
      fail("Push landed on the server as ", post_local, ", but the client ",
           "reported a failure after it, so .mergin/ may hold stale base ",
           "files. Do not push or pull this copy; take a fresh copy with ",
           "mm_download().")
    }
    return(post_local)
  }
  if (is.na(pre_num)) {
    fail("Push cannot be verified: the local version before the push is ",
         "unknown (no readable .mergin/mergin.json version).")
  }

  project <- mm_project_name(path)
  server <- tryCatch(mm_server_state(project,
                                             since = max(pre_num, 1L)),
                     error = function(e) e)
  if (inherits(server, "error")) {
    msg <- conditionMessage(server)
    if (grepl("HTTP Error:? 404|HTTP 404|404 ?: ?NOT FOUND", msg,
              ignore.case = TRUE)) {
      fail("Project ", project, " was not found on the server (HTTP 404). ",
           "The local .mergin/ may be stale: the project was removed, ",
           "renamed or moved to another workspace.\n", msg)
    }
    fail("Push could not be verified against the server, so it is not ",
         "reported as landed.\n", msg)
  }
  server_version <- server$version
  server_num <- server$num
  if (is.na(server_num)) {
    fail("Push could not be verified: the server listed no versions for ",
         project, ".")
  }
  n_pending <- pending$filtered$total

  if (server_num > pre_num) {
    ours <- mm_find_ours(project, server$versions, pre_num, pending)
    if (!is.null(ours)) {
      fail("Push landed on the server as ", ours$version, " but the local ",
           "metadata is still at ", pre_version, ". Do not push or pull this ",
           "copy: a pull can rebase your own changes onto themselves and ",
           "duplicate rows. Take a fresh copy with mm_download().",
           mm_ours_caveat(ours))
    }
    if (n_pending == 0 && !failure_marker) {
      cli::cli_alert_info(
        "Nothing to push; the server is at {server_version}, ahead of local {pre_version}. Pull to update."
      )
      return(pre_version)
    }
    fail("Server is at ", server_version, " but this push did NOT land ",
         "(local metadata still at ", pre_version, ") - another machine ",
         "pushed in the meantime. Pull and retry.")
  }
  if (server_num == pre_num) {
    if (failure_marker || n_pending > 0) {
      fail("Push did NOT create a new version - server is still at ",
           server_version, " with ", n_pending, " local change",
           if (n_pending != 1) "s", " pending (chunks upload, ",
           "finalize fails, CLI exits 0).")
    }
    cli::cli_alert_info("Nothing pushed - server remains at {server_version}")
    return(server_version)
  }
  fail("Server is at ", server_version, ", behind the local metadata (",
       pre_version, "). The local .mergin/ may be stale or the project ",
       "was replaced on the server.")
}

#' Locate the bundled Python helper script
#'
#' @param name Character. Script filename inside `inst/python/scripts/`.
#' @return Character. Absolute path to the script.
#' @keywords internal
mm_py_script <- function(name) {
  # `scripts/` ships with the package (only `.venv` is .Rbuildignore'd), so
  # unlike the binaries this needs no fallback chain.
  path <- file.path(
    system.file("python", package = "mm"), "scripts", name
  )
  if (!file.exists(path)) {
    stop("Mergin helper script not found: ", path, "\n",
         "Reinstall mm - this ships with the package.", call. = FALSE)
  }
  path
}

#' Locate a Python interpreter that can import mergin and pygeodiff
#'
#' Taken from the venv that also provides the mergin CLI - see
#' `.mm_python_bin()`. A bare PATH interpreter is never used: it would fail
#' much later, inside a subprocess, as a JSON parse error rather than a
#' missing dependency.
#'
#' @return Character. Absolute path to the python binary.
#' @keywords internal
mm_py_bin <- function() {
  .mm_python_bin("python")
}

#' List Version History of a Mergin Project
#'
#' Returns a tibble of every version on the server, optionally filtered by
#' date. Wraps `MerginClient.project_versions()` via a bundled helper script.
#'
#' @param project Character. Full project name as `namespace/project`.
#' @param since POSIXct, Date, or ISO-8601 string. Keep only versions created
#'   on or after this time. Default `NULL` (no lower bound).
#' @param until POSIXct, Date, or ISO-8601 string. Keep only versions created
#'   on or before this time. Default `NULL` (no upper bound).
#'
#' @return Tibble with columns `project`, `version`, `created` (POSIXct, UTC),
#'   `author`, `added`, `removed`, `updated`, `updated_diff`, `project_size`.
#'
#' @examples
#' \dontrun{
#' mm_history("acme/river_survey",
#'                    since = "2026-01-01")
#' }
#' @export
mm_history <- function(project, since = NULL, until = NULL) {
  chk::chk_string(project)
  if (!grepl("/", project, fixed = TRUE)) {
    stop("project must be 'namespace/project', got: ", project, call. = FALSE)
  }
  since_ts <- mm_as_posix(since, "since")
  until_ts <- mm_as_posix(until, "until")

  mm_check_auth()

  cli::cli_alert_info("Fetching version history: {project}")
  out <- mm_py_run(c("versions", "--project", project))

  versions <- jsonlite::fromJSON(paste(out, collapse = ""),
                                 simplifyDataFrame = FALSE)
  if (length(versions) == 0) {
    return(tibble::tibble(
      project = character(), version = character(),
      created = as.POSIXct(character(), tz = "UTC"),
      author = character(), added = integer(), removed = integer(),
      updated = integer(), updated_diff = integer(),
      project_size = double()
    ))
  }
  out_df <- tibble::tibble(
    project = project,
    version = vapply(versions, `[[`, character(1), "name"),
    created = as.POSIXct(
      vapply(versions, `[[`, character(1), "created"),
      format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"
    ),
    author = vapply(versions, `[[`, character(1), "author"),
    added = vapply(versions, function(v) v$changes$added, integer(1)),
    removed = vapply(versions, function(v) v$changes$removed, integer(1)),
    updated = vapply(versions, function(v) v$changes$updated, integer(1)),
    updated_diff = vapply(versions, function(v) v$changes$updated_diff,
                          integer(1)),
    project_size = vapply(versions, `[[`, numeric(1), "project_size")
  )
  if (!is.null(since_ts)) out_df <- out_df[out_df$created >= since_ts, ]
  if (!is.null(until_ts)) out_df <- out_df[out_df$created <= until_ts, ]
  out_df
}

#' Check a Mergin Version Tag
#'
#' A version is `"vN"`, or `NULL` where the caller allows it to mean HEAD.
#'
#' One implementation, because there is more than one caller and two copies of a
#' rule drift silently. It is also the guard that has to fire, rather than
#' a nicety: `chk::chk_string("")` passes, and the mergin client tests the version
#' with `if version:` before sending it, so an EMPTY STRING is falsy, never
#' reaches the server, and comes back as HEAD. A pin read from a blank cell
#' would resolve to "whatever is current" - a pin that silently is not a pin,
#' which is the whole failure this subsystem is being fixed for.
#'
#' `"v0"` is deliberately allowed. It is a valid shape and the server answers it
#' honestly with an empty listing, so nothing is being invented; and the same rule
#' is what `mm_changeset()` has always applied, so tightening it here
#' would quietly narrow a shipped function.
#'
#' @param version Character `"vN"`, or `NULL`.
#' @param allow_null Logical. Is `NULL` (meaning HEAD) acceptable?
#' @param arg Character. Argument name for the error message.
#' @return `invisible(version)`, or an error.
#' @keywords internal
mm_chk_version <- function(version, allow_null = FALSE,
                                   arg = "version") {
  if (is.null(version)) {
    if (allow_null) {
      return(invisible(version))
    }
    stop("`", arg, "` must be 'vN' (e.g. 'v86'), got NULL", call. = FALSE)
  }
  chk::chk_string(version)
  if (!grepl("^v\\d+$", version)) {
    stop("`", arg, "` must be 'vN' (e.g. 'v86'), got: ",
         encodeString(version, quote = '"'),
         if (allow_null) "\nUse NULL for the current HEAD." else "",
         call. = FALSE)
  }
  invisible(version)
}

#' Per-File Changes at a Mergin Project Version
#'
#' Returns a tibble of files added, removed, or updated at a specific
#' project version. Wraps `MerginClient.project_version_info()` via a
#' bundled helper script.
#'
#' @param project Character. Full project name as `namespace/project`.
#' @param version Character. Version tag, e.g. `"v86"`.
#'
#' @return Tibble with columns `project`, `version`, `change` (one of
#'   `"added"`, `"removed"`, `"updated"`), `path`, `size`, `checksum`,
#'   `mtime` (POSIXct, UTC), `diff` (`TRUE` for an update pushed as a geodiff
#'   rather than as the whole file) and `geodiff` (a list column: for a diff
#'   whose changeset carries a summary, a tibble of `table`, `insert`,
#'   `update` and `delete` row counts; `NULL` otherwise). The version itself is
#'   described by three attributes: `user_agent` (the client that pushed it,
#'   which tells, for example, the mobile app from the QGIS plugin or a
#'   script), `author` and `created` (POSIXct, UTC); each is `NA` when the
#'   server gave none.
#'
#' @examples
#' \dontrun{
#' cs <- mm_changeset("acme/river_survey", "v86")
#' attr(cs, "user_agent")
#' }
#' @export
mm_changeset <- function(project, version) {
  chk::chk_string(project)
  if (!grepl("/", project, fixed = TRUE)) {
    stop("project must be 'namespace/project', got: ", project, call. = FALSE)
  }
  mm_chk_version(version)

  mm_check_auth()

  cli::cli_alert_info("Fetching changeset: {project} {version}")
  out <- mm_py_run(
    c("changeset", "--project", project, "--version", version)
  )

  info <- jsonlite::fromJSON(paste(out, collapse = ""),
                             simplifyDataFrame = FALSE)
  res <- mm_changes_to_tibble(info$changes, project, version,
                              info$changesets)
  scalar <- function(x) {
    if (is.null(x) || length(x) != 1L || is.list(x)) NA_character_ else
      as.character(x)
  }
  attr(res, "user_agent") <- scalar(info$user_agent)
  attr(res, "author") <- scalar(info$author)
  attr(res, "created") <- as.POSIXct(sub("Z$", "", scalar(info$created)),
                                     format = "%Y-%m-%dT%H:%M:%OS",
                                     tz = "UTC")
  res
}

#' Flatten a mergin changes dict into a long tibble
#'
#' @param changes List with `added`, `removed`, `updated` keys, each a list
#'   of file dicts.
#' @param project Character scalar.
#' @param version Character scalar.
#' @param changesets List keyed by path, each holding the geodiff `summary` of
#'   a file updated as a diff, as the version record carries it. `NULL` when
#'   there are none.
#' @return Tibble with columns project, version, change, path, size,
#'   checksum, mtime, diff, geodiff.
#' @keywords internal
mm_changes_to_tibble <- function(changes, project, version,
                                 changesets = NULL) {
  empty <- tibble::tibble(
    project = character(), version = character(), change = character(),
    path = character(), size = double(), checksum = character(),
    mtime = as.POSIXct(character(), tz = "UTC"), diff = logical(),
    geodiff = list()
  )
  types <- c("added", "removed", "updated")
  unknown <- setdiff(names(changes), types)
  if (length(unknown) > 0) {
    cli::cli_alert_warning(
      "Ignoring unknown change types in {project} {version}: {unknown}"
    )
  }
  # A size, checksum or mtime the server left out, or sent as JSON null, is NA
  # rather than an error.
  fld <- function(files, key, na) {
    vapply(files, function(f) {
      v <- f[[key]]
      if (is.null(v) || length(v) != 1L || is.list(v)) na else v
    }, na)
  }
  summary_of <- function(path) {
    s <- changesets[[path]]$summary
    if (!length(s)) return(NULL)
    tibble::tibble(
      table = vapply(s, function(x) as.character(x$table), character(1)),
      insert = vapply(s, function(x) as.numeric(x$insert), numeric(1)),
      update = vapply(s, function(x) as.numeric(x$update), numeric(1)),
      delete = vapply(s, function(x) as.numeric(x$delete), numeric(1))
    )
  }
  rows <- lapply(types, function(t) {
    files <- changes[[t]]
    if (length(files) == 0) return(empty)
    path <- vapply(files, function(f) as.character(f$path), character(1))
    diff <- identical(t, "updated") &
      vapply(files, function(f) !is.null(f$diff), logical(1))
    tibble::tibble(
      project = project,
      version = version,
      change = t,
      path = path,
      size = fld(files, "size", NA_real_),
      checksum = fld(files, "checksum", NA_character_),
      mtime = as.POSIXct(
        fld(files, "mtime", NA_character_),
        format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"
      ),
      diff = diff,
      geodiff = lapply(seq_along(path), function(i) {
        if (diff[[i]]) summary_of(path[[i]]) else NULL
      })
    )
  })
  result <- do.call(rbind, rows)
  if (is.null(result)) empty else result
}

#' Coerce a since/until argument to POSIXct
#'
#' @param x `NULL`, POSIXct, Date, or ISO-8601 character.
#' @param arg Character scalar argument name (for error messages).
#' @return POSIXct in UTC, or `NULL`.
#' @keywords internal
mm_as_posix <- function(x, arg) {
  if (is.null(x)) return(NULL)
  if (inherits(x, "POSIXct")) return(x)
  # lubridate::as_datetime is explicit about tz - avoids base R's quirk where
  # as.POSIXct on a Date or bare date string can be parsed in the system tz
  # before being labelled UTC.
  if (inherits(x, "Date")) return(lubridate::as_datetime(x, tz = "UTC"))
  if (is.character(x) && length(x) == 1) {
    ts <- suppressWarnings(lubridate::as_datetime(x, tz = "UTC"))
    if (!is.na(ts)) return(ts)
  }
  stop("`", arg, "` must be NULL, Date, POSIXct, or ISO-8601 string",
       call. = FALSE)
}

#' Health Check for the Mergin Subsystem
#'
#' Runs a set of pass/fail checks on the dependencies mm's functions
#' need: Python venv, `mergin-client` importable, `pygeodiff` importable, auth
#' environment variables set, and (optionally) server reachable. Intended to
#' be run before field deployments or when debugging a broken mergin workflow.
#'
#' @param server Logical. If `TRUE` (default), additionally ping the Mergin
#'   server with current auth (no project required - uses
#'   `client.server_version()`). Set `FALSE` to skip network checks.
#'
#' @return Invisible logical. `TRUE` only when every *attempted* check
#'   passes. Checks skipped because a prerequisite failed (e.g. py_import
#'   when venv is missing) are counted as failures so the return value
#'   is honest.
#'
#' @examples
#' \dontrun{
#' mm_healthcheck()
#' mm_healthcheck(server = FALSE)
#' }
#' @export
mm_healthcheck <- function(server = TRUE) {
  chk::chk_flag(server)

  # Initialise every expected key to FALSE up front so a skipped check
  # can never silently count as a pass via NULL being dropped by unlist().
  results <- list(
    venv = FALSE, cli = FALSE, mergin_client = FALSE, pygeodiff = FALSE,
    auth = FALSE
  )
  if (server) results$server <- FALSE

  # Reporting which tier provided each binary is the whole point when the
  # complaint is "it works in the terminal but not in RStudio".
  py_path <- tryCatch(mm_py_bin(), error = function(e) NULL)
  if (is.null(py_path)) {
    cli::cli_alert_danger(
      "no python providing mergin/pygeodiff found."
    )
    cli::cli_alert_info("Try: uv tool install mergin-client")
  } else {
    cli::cli_alert_success("python at {py_path}")
    .mm_alert_source(.mm_python_source(py_path))
    results$venv <- TRUE
  }

  bin_path <- tryCatch(mm_bin(), error = function(e) NULL)
  if (is.null(bin_path)) {
    cli::cli_alert_danger("mergin CLI not found.")
    cli::cli_alert_info("Try: uv tool install mergin-client")
  } else {
    cli::cli_alert_success("mergin CLI at {bin_path}")
    .mm_alert_source(.mm_python_source(bin_path))
    results$cli <- TRUE
  }

  if (results$venv) {
    py_import <- function(mod) {
      out <- system2(py_path, args = c("-c", shQuote(paste0("import ", mod))),
                     stdout = TRUE, stderr = TRUE)
      status <- attr(out, "status")
      is.null(status) || identical(status, 0L)
    }
    if (py_import("mergin")) {
      cli::cli_alert_success("mergin-client importable")
      results$mergin_client <- TRUE
    } else {
      cli::cli_alert_danger("mergin-client import failed")
    }
    if (py_import("pygeodiff")) {
      cli::cli_alert_success("pygeodiff importable")
      results$pygeodiff <- TRUE
    } else {
      cli::cli_alert_danger("pygeodiff import failed")
    }
  }

  results$auth <- tryCatch({
    mm_check_auth()
    cli::cli_alert_success("mergin auth env vars set")
    TRUE
  }, error = function(e) {
    cli::cli_alert_danger(conditionMessage(e))
    FALSE
  })

  if (server && results$venv && results$mergin_client && results$auth) {
    script <- mm_py_script("mergin_history.py")
    out <- system2(py_path, args = c(shQuote(script), "ping"),
                   stdout = TRUE, stderr = TRUE)
    status <- attr(out, "status")
    if (is.null(status) || identical(status, 0L)) {
      cli::cli_alert_success("server reachable (version {paste(out, collapse = '')})")
      results$server <- TRUE
    } else {
      cli::cli_alert_danger("server unreachable (exit {status})")
    }
  }

  ok <- all(unlist(results))
  if (ok) {
    cli::cli_alert_success("mergin subsystem healthy")
  } else {
    cli::cli_alert_warning("mergin subsystem has issues - see above")
  }
  invisible(ok)
}

#' Row-level Diff of a Mergin Project Layer Between Two Versions
#'
#' Downloads a GPKG layer at two points in time and returns a tibble of
#' the row-level changes (inserts, updates, deletes) between them. Uses
#' `pygeodiff` locally after extracting the target layer into single-table
#' temp copies, which sidesteps cross-layer schema drift.
#'
#' @param project Character. Full Mergin project name as `namespace/project`.
#' @param path Character. GPKG file path within the project,
#'   e.g. `"background_layers.gpkg"`.
#' @param layer Character. Table/layer name inside the GPKG,
#'   e.g. `"whse_basemapping.fwa_watershed_groups_poly"`.
#' @param from Date, POSIXct, ISO-8601 string, or `"vN"`. The starting
#'   point. When a date/time is given, the last project version created
#'   strictly before that time is used.
#' @param to Optional. Same types as `from`. Defaults to the server HEAD.
#' @param key Optional character. Name of the column to treat as the stable
#'   primary key for row matching. **Strongly recommended.** Without this,
#'   pygeodiff matches rows on sqlite's `fid` (rowid), which gets renumbered
#'   whenever a row is inserted - so a single real insert often reports as
#'   one insert plus N updates for every row whose rowid shifted.
#'
#' @return Long tibble with columns `project`, `from_version`, `to_version`,
#'   `table`, `row`, `change` (`"insert"`, `"update"`, or `"delete"`),
#'   `column_name`, `old`, `new`. Pivot wide with
#'   `tidyr::pivot_wider(names_from = column_name, values_from = new)` for a
#'   row-per-change view.
#'
#' @examples
#' \dontrun{
#' # Which watershed groups were added to field_2024 since 2025-03-31?
#' d <- mm_diff(
#'   project = "acme/field_2024",
#'   path    = "background_layers.gpkg",
#'   layer   = "whse_basemapping.fwa_watershed_groups_poly",
#'   from    = "2025-03-31",
#'   key     = "watershed_group_code"
#' )
#' # Inserts only - one row per new group
#' library(dplyr); library(tidyr)
#' d |>
#'   filter(change == "insert") |>
#'   mutate(new = sapply(new, function(x) if (is.null(x)) NA
#'                                         else as.character(x))) |>
#'   select(row, column_name, new) |>
#'   pivot_wider(names_from = column_name, values_from = new) |>
#'   select(any_of(c("watershed_group_code", "watershed_group_name")))
#' }
#' @export
mm_diff <- function(project, path, layer, from, to = NULL,
                            key = NULL) {
  chk::chk_string(project)
  chk::chk_string(path)
  chk::chk_string(layer)
  if (!is.null(key)) chk::chk_string(key)
  if (!grepl("/", project, fixed = TRUE)) {
    stop("project must be 'namespace/project', got: ", project, call. = FALSE)
  }

  mm_check_auth()

  from_v <- mm_resolve_version(project, from, "from")
  to_v <- mm_resolve_version(project, to, "to")
  if (identical(from_v, to_v)) {
    stop("from and to resolve to the same version (", from_v, ")",
         call. = FALSE)
  }

  tmp <- fs::path(tempfile(pattern = "mm_diff_"))
  fs::dir_create(tmp)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  old_path <- fs::path(tmp, paste0(from_v, "_", basename(path)))
  new_path <- fs::path(tmp, paste0(to_v, "_", basename(path)))

  mm_download_file(project, path, from_v, old_path)
  mm_download_file(project, path, to_v, new_path)

  cli::cli_alert_info("Computing diff: {project} {from_v} -> {to_v} ({layer})")
  diff_args <- c("diff-local",
                 "--old-file", old_path,
                 "--new-file", new_path,
                 "--layer", layer)
  if (!is.null(key)) diff_args <- c(diff_args, "--key", key)
  out <- mm_py_run(diff_args)

  data <- jsonlite::fromJSON(paste(out, collapse = ""),
                             simplifyDataFrame = FALSE)
  mm_geodiff_to_tibble(data, project, from_v, to_v, layer)
}

#' Download a file from a Mergin project at a specific version
#'
#' @param project Character. `namespace/project`.
#' @param path Character. Path within the project.
#' @param version Character. `"vN"`.
#' @param dest Character. Local destination path (file, not directory).
#' @return Invisible `dest`.
#' @keywords internal
mm_download_file <- function(project, path, version, dest) {
  # `mm_diff()` reaches the server through here rather than through
  # `mm_files()`, so this is the only place that covers the diff path.
  # Both versions have already been through `mm_resolve_version()` by
  # the time they arrive, so this costs nothing and closes the last R-side hole.
  mm_chk_version(version)
  cli::cli_alert_info("Downloading {path} @ {version}")
  mm_py_run(
    c("download-file", "--project", project, "--path", path,
      "--version", version, "--dest", dest),
    what = paste0("download-file for ", path, " @ ", version)
  )
  if (!file.exists(dest)) {
    stop("download completed but destination not found: ", dest,
         call. = FALSE)
  }
  invisible(dest)
}

#' Resolve a when-spec to a Mergin version tag
#'
#' Accepts `"vN"` directly, `NULL` (-> current HEAD), or a date-ish value
#' which is converted to the last version strictly before the date.
#'
#' @param project Character. `namespace/project`.
#' @param when Date, POSIXct, ISO-8601 string, `"vN"`, or `NULL`.
#' @param arg Character. Argument name for error messages.
#' @return Character scalar `"vN"`.
#' @keywords internal
mm_resolve_version <- function(project, when, arg = "when") {
  if (is.null(when)) {
    # A failed call must not reach fromJSON() as an empty string, which reports
    # `lexical error: invalid char in json text` and names neither the script
    # nor the project.
    out <- mm_py_run(
      c("versions", "--project", project),
      what = paste("mergin_history.py versions for", project)
    )
    versions <- jsonlite::fromJSON(paste(out, collapse = ""),
                                   simplifyDataFrame = FALSE)
    if (length(versions) == 0) {
      stop("No versions on server for ", project, call. = FALSE)
    }
    return(versions[[length(versions)]]$name)
  }
  if (is.character(when) && length(when) == 1 && grepl("^v\\d+$", when)) {
    return(when)
  }
  ts <- mm_as_posix(when, arg)
  h <- mm_history(project)
  h <- h[order(h$created), ]
  prior <- h[h$created < ts, ]
  if (nrow(prior) == 0) {
    stop("No version exists before ", format(ts), " for ", project,
         " (earliest is ", format(h$created[1]), ")", call. = FALSE)
  }
  prior$version[nrow(prior)]
}

#' Flatten pygeodiff list_changes JSON into a long tibble
#'
#' @param data List parsed from pygeodiff JSON (top-level `geodiff` key).
#' @param project,from_version,to_version,layer Character scalars for
#'   attaching to the tibble.
#' @return Long tibble.
#' @keywords internal
mm_geodiff_to_tibble <- function(data, project, from_version,
                                         to_version, layer) {
  empty <- tibble::tibble(
    project = character(), from_version = character(),
    to_version = character(), table = character(), row = integer(),
    change = character(), column_name = character(),
    old = list(), new = list()
  )
  entries <- data$geodiff
  if (length(entries) == 0) return(empty)

  rows_list <- list()
  row_counter <- 0L
  for (e in entries) {
    if (!identical(e$table, layer)) next
    row_counter <- row_counter + 1L
    for (ch in e$changes) {
      rows_list[[length(rows_list) + 1L]] <- tibble::tibble(
        project = project,
        from_version = from_version,
        to_version = to_version,
        table = e$table,
        row = row_counter,
        change = e$type,
        column_name = ch$column_name %||% NA_character_,
        old = list(ch$old),
        new = list(ch$new)
      )
    }
  }
  if (length(rows_list) == 0) return(empty)
  do.call(rbind, rows_list)
}

#' Null-coalescing operator (local copy)
#' @keywords internal
#' @noRd
`%||%` <- function(a, b) if (is.null(a)) b else a

#' List Collaborators on Mergin Projects
#'
#' Build a tibble of user permissions across one or more Mergin projects,
#' read from the server through the bundled helper
#' (`MerginClient.project_user_permissions()`). When `project` is `NULL`,
#' every project [mm_list()] finds in `namespace` is read.
#'
#' These are the grants made on the project itself. A user who holds a role
#' through the workspace, the project's creator among them, is not listed.
#'
#' Each user appears once per project, with the highest role held: `owner`,
#' `writer`, `editor` (servers at 2024.4.0 or later) or `reader`. A project
#' whose access cannot be read is an error, never an empty result: `mergin
#' share` prints a failed login and exits 0, which used to read as "no
#' collaborators".
#'
#' @param project Character vector of full project names as
#'   `namespace/project`. If `NULL`, all projects under `namespace` are
#'   listed. Exactly one of `project` or `namespace` must be supplied.
#' @param namespace Character scalar. Workspace to enumerate when
#'   `project` is `NULL`.
#'
#' @return Tibble with columns `project`, `user`, `permissions`.
#'
#' @examples
#' \dontrun{
#' mm_collaborators("acme/river_survey")
#' mm_collaborators(namespace = "acme")
#' }
#' @export
mm_collaborators <- function(project = NULL, namespace = NULL) {
  if (is.null(project) && is.null(namespace)) {
    stop("Supply either `project` or `namespace`.", call. = FALSE)
  }
  if (!is.null(project) && !is.null(namespace)) {
    stop("Supply only one of `project` or `namespace`, not both.",
         call. = FALSE)
  }

  # Validate inputs before touching auth or the venv binary - a
  # bad argument must not error with "mergin CLI not found".
  if (is.null(project)) {
    chk::chk_string(namespace)
  } else {
    chk::chk_character(project)
    bad <- !grepl("^[^/]+/[^/]+$", project)
    if (any(bad)) {
      stop("project entries must be 'namespace/project', got: ",
           paste(project[bad], collapse = ", "), call. = FALSE)
    }
  }

  mm_check_auth()

  # One lister, not a CLI one and an API one. This used to parse `mergin
  # list-projects` tabular output with a regex that discarded the size and
  # version it carried; `mm_list()` asks the API and keeps them.
  if (is.null(project)) {
    project <- mm_list(namespace)$project
  }

  empty <- tibble::tibble(
    project = character(), user = character(), permissions = character()
  )
  if (length(project) == 0) return(empty)

  rows <- lapply(project, function(p) {
    cli::cli_alert_info("Fetching collaborators: {p}")
    access <- mm_py_json(c("collaborators", "--project", p),
                         paste("the collaborators of", p))
    mm_access_to_tibble(access, p)
  })

  do.call(rbind, rows)
}

#' One row per user, with the highest role a project's access lists give
#'
#' A role's list also holds everyone above it (an owner is in `writers` and
#' `readers` too), so each user is kept at the first role, highest first, whose
#' list holds them. `editors` is absent on a server without that role.
#'
#' @param access List from the helper's `collaborators`: `owners`, `writers`,
#'   `readers` and optionally `editors`, each usernames.
#' @param project Character scalar project name (for the project column).
#' @return Tibble with columns `project`, `user`, `permissions`.
#' @keywords internal
mm_access_to_tibble <- function(access, project) {
  lists <- c(owner = "owners", writer = "writers", editor = "editors",
             reader = "readers")
  if (!is.list(access) ||
        !all(c("owners", "writers", "readers") %in% names(access))) {
    stop("The access record for ", project, " carries no owners, writers ",
         "and readers lists.", call. = FALSE)
  }
  user <- character(0)
  role <- character(0)
  for (r in names(lists)) {
    held <- setdiff(unique(as.character(unlist(access[[lists[[r]]]]))), user)
    user <- c(user, held)
    role <- c(role, rep(r, length(held)))
  }
  tibble::tibble(project = rep(project, length(user)), user = user,
                 permissions = role)
}

#' Share a Mergin Project with a Collaborator
#'
#' Grant another Mergin user access to a project. Wraps `mergin share-add`
#' from the mergin-client CLI (see `mm_bin()`).
#'
#' `share-add` prints a failed login and exits 0, so the grant is read back
#' with [mm_collaborators()]: `user` must be listed with the role asked or a
#' higher one (reader < editor < writer < owner), compared without regard to
#' case. A higher role already held stands, since `share-add` only adds, and
#' raises a `warning()`. Anything else is an error carrying the CLI output,
#' including a grant that cannot be read back.
#'
#' @param name Character. Full Mergin project name as `namespace/project`.
#' @param user Character. Mergin username to grant access to (not an email:
#'   the project's access lists hold usernames).
#' @param permissions Character. One of `"reader"`, `"editor"`, `"writer"` or
#'   `"owner"`. `"editor"` needs a server at 2024.4.0 or later; an older one
#'   refuses it.
#'
#' @return Invisible character - the username that was granted access.
#'
#' @examples
#' \dontrun{
#' mm_share("acme/creek_2026", "field_tech_1", "writer")
#' }
#' @export
mm_share <- function(name, user,
                     permissions = c("reader", "editor", "writer", "owner")) {
  permissions <- match.arg(permissions)
  chk::chk_string(name)
  chk::chk_string(user)
  if (!grepl("^[^/]+/[^/]+$", name)) {
    stop("name must be in the form 'namespace/project', got: ", name,
         call. = FALSE)
  }

  mm_check_auth()
  mergin_bin <- mm_bin()

  cli::cli_alert_info("Sharing {name} with {user} ({permissions})")
  # share-add catches nothing: a refused role or a missing project is a
  # traceback and exit 1, which raises here. A failed login exits 0.
  result <- mm_run(
    mergin_bin, c("share-add", name, user, "--permissions", permissions),
    what = "mm_share(): mergin share-add", merge = TRUE
  )

  roles <- c("reader", "editor", "writer", "owner")
  collab <- tryCatch(mm_collaborators(name), error = function(e) e)
  if (inherits(collab, "error")) {
    stop("mm_share(): mergin share-add ran but the grant to ", user,
         " could not be verified: ", conditionMessage(collab),
         mm_cli_tail(result), call. = FALSE)
  }
  held <- collab$permissions[tolower(collab$user) == tolower(user)]
  rank <- if (length(held)) max(match(held, roles)) else 0L
  if (rank < match(permissions, roles)) {
    stop("mm_share(): ", user, " is not listed on ", name, " as ",
         permissions, " or above after mergin share-add",
         if (rank > 0L) paste0(" (holds ", roles[[rank]], ")"), ". `user` ",
         "must be a Mergin username, not an email.", mm_cli_tail(result),
         call. = FALSE)
  }
  if (rank > match(permissions, roles)) {
    warning("mm_share(): ", user, " already holds ", roles[[rank]], " on ",
            name, "; share-add only adds, so that role stands.",
            call. = FALSE)
  }

  cli::cli_alert_success("Shared {name} with {user} ({permissions})")
  invisible(user)
}

# ---- Inspect and fetch without cloning -------------------------------
#
# A project is orders of magnitude larger than the file you usually want out of
# it: one measured project was 327 MB and its `.qgs` 2.2 MB, 0.7%. Cloning to
# read a project file is transfer we do not need, and every harvest downstream
# starts here.

#' Run a Mergin binary and keep what it says
#'
#' The one place a Mergin subprocess is started: the helper's Python and the
#' `mergin` CLI both come through here. Two jobs, each of which used to be
#' repeated at every call site and got missed at some of them.
#'
#' * **Quoting.** `system2()` runs through `/bin/sh -c`, so an argument
#'   holding a space or a shell metacharacter splits or misparses. Every
#'   argument is `shQuote()`d here, and callers pass raw values - a caller
#'   that quotes as well would be quoted twice.
#' * **stderr.** It is captured to a file and folded into the error on a
#'   non-zero exit, so the helper's own `SystemExit("...")` text reaches the R
#'   error rather than scrolling past on the console. With `merge = TRUE` it is
#'   interleaved with stdout instead, which is what the CLI's progress and
#'   error lines need.
#'
#' @param bin Character. The binary.
#' @param args Character. Raw arguments, unquoted.
#' @param what Character. What is being run, for the error message.
#' @param dir Character or `NULL`. Working directory for the call.
#' @param merge Logical. Interleave stderr with stdout.
#' @param error Logical. Raise on a non-zero exit.
#' @return Character vector of stdout lines, with attributes `status`
#'   (integer, 0 on success) and `stderr` (character).
#' @keywords internal
mm_run <- function(bin, args, what, dir = NULL, merge = FALSE,
                           error = TRUE) {
  err_file <- tempfile("mm_stderr_")
  on.exit(unlink(err_file), add = TRUE)
  run <- function() {
    # system2() warns on a non-zero exit; the status is reported below.
    suppressWarnings(system2(
      bin, args = shQuote(as.character(args)), stdout = TRUE,
      stderr = if (merge) TRUE else err_file
    ))
  }
  out <- if (is.null(dir)) run() else withr::with_dir(dir, run())
  status <- attr(out, "status")
  status <- if (is.null(status)) 0L else as.integer(status)
  err <- if (!merge && file.exists(err_file)) {
    readLines(err_file, warn = FALSE)
  } else {
    character(0)
  }
  if (error && status != 0L) {
    tail_of <- function(x) paste(utils::tail(x[nzchar(x)], 20), collapse = "\n")
    detail <- c(
      if (length(err)) paste0("stderr:\n", tail_of(err)),
      if (length(out)) paste0("output:\n", tail_of(as.character(out)))
    )
    stop(what, " failed (exit ", status, ")",
         if (length(detail)) paste0("\n", paste(detail, collapse = "\n")),
         call. = FALSE)
  }
  out <- as.character(out)
  attr(out, "status") <- status
  attr(out, "stderr") <- err
  out
}

#' Run a `mergin_history.py` subcommand
#'
#' @param args Character. Raw arguments after the script path.
#' @param what Character or `NULL`. Defaults to `"mergin_history.py <cmd>"`.
#' @param error Logical. Raise on a non-zero exit.
#' @return As [mm_run()].
#' @keywords internal
mm_py_run <- function(args, what = NULL, error = TRUE) {
  if (is.null(what)) what <- paste("mergin_history.py", args[[1]])
  mm_run(mm_py_bin(),
                 c(mm_py_script("mergin_history.py"), args),
                 what = what, error = error)
}

#' Run a `mergin_history.py` subcommand and parse its JSON
#'
#' The helper's exit code alone is not trusted, so a run that exits 0 with
#' unparseable output is an error rather than an empty result.
#'
#' @param args Character vector of arguments after the script path.
#' @param what Character. What was being fetched, for messages.
#' @return The parsed JSON, with `simplifyDataFrame = FALSE`.
#' @keywords internal
mm_py_json <- function(args, what) {
  mm_check_auth()
  out <- mm_py_run(args)
  txt <- paste(out, collapse = "")
  parsed <- tryCatch(
    jsonlite::fromJSON(txt, simplifyDataFrame = FALSE),
    error = function(e) NULL
  )
  if (is.null(parsed)) {
    stop("Could not read ", what, " - the helper exited 0 but returned no ",
         "usable JSON.\nOutput: ", substr(txt, 1, 200), call. = FALSE)
  }
  parsed
}

#' Workspaces Visible to the Authenticated Mergin Account
#'
#' Which Mergin workspaces this account can see, and the role it holds in each.
#'
#' A project's namespace is not derivable from anything in this repository, and
#' the server answers a wrong one with `HTTP 404` and no hint about what was
#' wrong. The obvious workaround - reading `workspace$name` out of a cloned
#' project's `.mergin/mergin.json` - needs the clone that [mm_file_get()]
#' exists to avoid. This asks the server instead.
#'
#' @return Tibble with columns `id`, `name`, `role`.
#'
#' @examples
#' \dontrun{
#' mm_workspaces()
#' #> id     name      role
#' #> 1234  acme  owner
#' }
#' @family mergin
#' @export
mm_workspaces <- function() {
  rows <- mm_py_json("workspaces", "the workspace list")
  if (length(rows) == 0) {
    return(tibble::tibble(id = integer(), name = character(),
                          role = character()))
  }
  chr <- function(key) {
    vapply(rows, function(r) {
      v <- r[[key]]
      if (is.null(v)) NA_character_ else as.character(v)
    }, character(1))
  }
  tibble::tibble(
    id = suppressWarnings(as.integer(chr("id"))),
    name = chr("name"),
    role = chr("role")
  )
}

#' The workspace to use when the caller did not name one
#'
#' The one whose role is `owner`. Guessing is not an option: a wrong namespace
#' is an `HTTP 404` with nothing to go on, so zero or several owned workspaces
#' errors while **naming the candidates** rather than picking.
#'
#' @return Character scalar.
#' @keywords internal
mm_workspace_default <- function() {
  ws <- mm_workspaces()
  owned <- ws$name[!is.na(ws$role) & ws$role == "owner"]
  if (length(owned) == 1L) {
    return(owned)
  }
  seen <- if (nrow(ws) == 0) {
    "none"
  } else {
    paste0(ws$name, " (", ws$role, ")", collapse = ", ")
  }
  stop(
    if (length(owned) == 0L) {
      "No workspace is owned by this account, so none can be the default."
    } else {
      paste0("Several owned workspaces: ", paste(owned, collapse = ", "), ".")
    },
    "\nPass `workspace =` explicitly. Visible: ", seen,
    call. = FALSE
  )
}

#' Storage a Mergin Workspace Uses Against Its Quota
#'
#' Reads the workspace's usage record from the server, so a caller can check
#' that a large push fits before making it.
#'
#' @param workspace Character. Workspace name. `NULL` (default) resolves the
#'   one this account owns - see [mm_workspaces()].
#'
#' @return One-row tibble: `workspace`, `storage_usage` and `storage_quota`
#'   (bytes).
#'
#' @examples
#' \dontrun{
#' u <- mm_workspace_usage()
#' u$storage_quota - u$storage_usage
#' }
#' @family mergin
#' @export
mm_workspace_usage <- function(workspace = NULL) {
  if (is.null(workspace)) {
    workspace <- mm_workspace_default()
  }
  chk::chk_string(workspace)
  ws <- mm_workspaces()
  id <- ws$id[!is.na(ws$name) & ws$name == workspace]
  if (length(id) != 1L || is.na(id)) {
    stop("Workspace not visible to this account: ", workspace,
         "\nVisible: ",
         if (nrow(ws)) paste(ws$name, collapse = ", ") else "none",
         call. = FALSE)
  }
  u <- mm_py_json(c("workspace-usage", "--id", id),
                  paste("the usage of", workspace))
  num <- function(x) {
    if (is.null(x) || length(x) != 1L || is.list(x)) NA_real_ else
      as.numeric(x)
  }
  out <- tibble::tibble(
    workspace = workspace,
    storage_usage = num(u$storage$usage),
    storage_quota = num(u$storage$quota)
  )
  if (is.na(out$storage_usage) || is.na(out$storage_quota)) {
    stop("The usage record for ", workspace, " carries no storage usage ",
         "and quota.", call. = FALSE)
  }
  out
}

#' List Mergin Projects Without Cloning Them
#'
#' Every project in a workspace, with the version, size and conflict state the
#' server reports. Nothing is downloaded.
#'
#' `size` is bytes rather than a formatted string, because the point of this
#' function is deciding what is worth fetching.
#'
#' @param workspace Character. Mergin workspace (namespace). `NULL` (default)
#'   resolves the one this account owns - see [mm_workspaces()].
#'
#' @return Tibble with columns `project` (`namespace/name`), `version`, `size`
#'   (bytes), `updated` (POSIXct, UTC), `permissions` (the granted ones, e.g.
#'   `"delete,update,upload"`) and `has_conflict`.
#'
#' @examples
#' \dontrun{
#' mm_list()
#' mm_list("acme")
#' }
#' @family mergin
#' @export
mm_list <- function(workspace = NULL) {
  if (is.null(workspace)) {
    workspace <- mm_workspace_default()
  }
  chk::chk_string(workspace)
  cli::cli_alert_info("Listing projects: {workspace}")
  rows <- mm_py_json(
    c("projects-list", "--namespace", workspace), "the project list"
  )
  empty <- tibble::tibble(
    project = character(), version = character(), size = double(),
    updated = as.POSIXct(character(), tz = "UTC"),
    permissions = character(), has_conflict = logical()
  )
  if (length(rows) == 0) {
    return(empty)
  }
  pluck <- function(key, fn, empty_val) {
    vapply(rows, function(r) {
      v <- r[[key]]
      if (is.null(v) || length(v) == 0) empty_val else fn(v[[1]])
    }, empty_val)
  }
  tibble::tibble(
    project = paste0(pluck("namespace", as.character, NA_character_), "/",
                     pluck("name", as.character, NA_character_)),
    version = pluck("version", as.character, NA_character_),
    size = pluck("disk_usage", as.numeric, NA_real_),
    updated = as.POSIXct(pluck("updated", as.character, NA_character_),
                         format = "%Y-%m-%dT%H:%M:%OSZ", tz = "UTC"),
    # `permissions` is a named set of booleans (`delete`, `update`, `upload`),
    # not a role string - pasting the values gives "TRUE,TRUE,TRUE". Keep the
    # names of the ones actually granted.
    permissions = vapply(rows, function(r) {
      p <- r[["permissions"]]
      if (is.null(p) || length(p) == 0) {
        return(NA_character_)
      }
      granted <- names(p)[vapply(p, isTRUE, logical(1))]
      if (length(granted) == 0) "" else paste(sort(granted), collapse = ",")
    }, character(1)),
    has_conflict = pluck("has_conflict", as.logical, NA)
  )
}

#' List the Files in a Mergin Project Without Cloning It
#'
#' What a project holds, at HEAD or at a given version. This is how a caller
#' learns the path to pass to [mm_file_get()] - the `.qgs` is named after
#' the project by convention, but a convention is not a guarantee.
#'
#' @section Reading at a pinned version:
#'
#' Any version, not just HEAD. That is what makes a rebuild reproducible
#' rather than dependent on when it ran: a consumer holding a committed list of
#' `(project, version)` pins gets the same answer next season, after the project
#' has moved on. Every non-HEAD read used to fail with `HTTP 404`.
#'
#' A version is `"vN"` or `NULL`, and nothing else - `""` in particular is
#' refused. It looks harmless and is the shape a blank cell in a pin list takes,
#' and the mergin client tests the version with `if version:` before sending it,
#' so an empty string never reaches the server and HEAD comes back wearing the
#' pin's label. Zero padding is fine: the server reads `"v018"` as `"v18"`, and
#' the `version` attribute reports what it actually resolved.
#'
#' @param project Character. `namespace/project`.
#' @param version Character. `"vN"`, or `NULL` (default) for HEAD.
#'
#' @return Tibble with columns `path`, `size` (bytes), `checksum` and `mtime`
#'   (POSIXct, UTC). The version actually read is attached as the `version`
#'   attribute, since `NULL` resolves server-side.
#'
#' @examples
#' \dontrun{
#' files <- mm_files("acme/demo")
#' files[grepl("\\.qgs$", files$path), ]
#' attr(files, "version")
#'
#' # Read a project as it stood at a pinned version, not as it stands now.
#' old <- mm_files("acme/demo", version = "v10")
#' nrow(old)
#' }
#' @family mergin
#' @export
mm_files <- function(project, version = NULL) {
  chk::chk_string(project)
  if (!grepl("/", project, fixed = TRUE)) {
    stop("project must be 'namespace/project', got: ", project, call. = FALSE)
  }
  mm_chk_version(version, allow_null = TRUE)
  args <- c("project-files", "--project", project)
  if (!is.null(version)) args <- c(args, "--version", version)
  res <- mm_py_json(args, paste("the file list for", project))

  files <- res$files
  out <- if (length(files) == 0) {
    tibble::tibble(path = character(), size = double(),
                   checksum = character(),
                   mtime = as.POSIXct(character(), tz = "UTC"))
  } else {
    chr <- function(key) {
      vapply(files, function(f) {
        v <- f[[key]]
        if (is.null(v)) NA_character_ else as.character(v)
      }, character(1))
    }
    tibble::tibble(
      path = chr("path"),
      size = suppressWarnings(as.numeric(chr("size"))),
      checksum = chr("checksum"),
      mtime = as.POSIXct(chr("mtime"), format = "%Y-%m-%dT%H:%M:%OSZ",
                         tz = "UTC")
    )
  }
  attr(out, "version") <- res$version
  out
}

#' Which Files in a Mergin Project Are in Conflict
#'
#' [mm_list()] reports `has_conflict` per **project**, straight from the
#' server. That is the right signal for "does this project need attention" and
#' the wrong one for "is it safe to read this file", because it cannot
#' distinguish a conflict over an empty rebuilt form from one holding a season's
#' records. This resolves it to the file level.
#'
#' Measured on one working project: it reported
#' `has_conflict = TRUE` and carries eight conflicted copies, of which the four
#' current-season ones are empty. A consumer failing closed on the project flag
#' refuses to read the project over four empty files; one ignoring it silently
#' drops whatever a populated conflict holds. Knowing *which files* is the only
#' thing between those two.
#'
#' @section What is and is not derived from the server:
#'
#' The **candidate set** comes from [mm_files()] - the server's own
#' listing at a given version - rather than from a walk of somebody's clone,
#' which is what makes this usable without one.
#'
#' The **parse is a regular expression**, because there is no structured field
#' to read: a conflicted copy is an ordinary file whose name encodes its author
#' and divergence version. So the claim here is not that a regex is avoided, it
#' is that the pattern is anchored to Mergin's actual naming and has a tested
#' negative case - as against matching the substring `"conflicted"`, which a
#' file legitimately named `notes (conflicted requirements).md` also satisfies.
#'
#' Two details that make the difference between a working guard and one that
#' silently never fires:
#'
#' - **The extension is on the far side of the parenthetical.** Stripping from
#'   `" (conflicted copy"` onwards turns `form_plots (conflicted copy, u
#'   v95).gpkg` into `form_plots`, which never matches the `form_plots.gpkg`
#'   a caller is about to read. It is reattached here.
#' - **Matching is on the full path**, not the basename, so a stale conflict
#'   under `data_field/2023/archive/` cannot be mistaken for one over a
#'   same-named file at the project root.
#'
#' @section What this does not tell you:
#'
#' Whether the conflicted copy holds any records. The file listing carries a
#' size and no row count, and none is derivable - an empty 53-column GeoPackage
#' is a nonzero and unpredictable size. Deciding that means fetching the file
#' with [mm_file_get()] and opening it, which is the caller's call to
#' make: a listing function that quietly starts transferring files is a worse
#' thing to have than an extra step.
#'
#' @param project Character. `namespace/project`.
#' @param version Character. `"vN"`, or `NULL` (default) for HEAD.
#'
#' @return Tibble with one row per conflicted copy: `path` (the copy),
#'   `base_path` (the file it is a copy of), `base_present` (whether the project
#'   still holds that file at this version), `author`, `version` (the version
#'   the author diverged from), and `size`, `checksum` and `mtime` passed
#'   through from the listing. Zero rows, with those columns, when there are no
#'   conflicts.
#'
#' @examples
#' \dontrun{
#' cf <- mm_conflicts("acme/river_survey")
#'
#' # Is anything in conflict with a file I am about to read?
#' cf[cf$base_path %in% c("form_plots.gpkg", "form_samples.gpkg"), ]
#' }
#' @family mergin
#' @export
mm_conflicts <- function(project, version = NULL) {
  chk::chk_string(project)
  mm_chk_version(version, allow_null = TRUE)

  files <- mm_files(project, version = version)

  empty <- tibble::tibble(
    path = character(), base_path = character(), base_present = logical(),
    author = character(), version = character(), size = double(),
    checksum = character(), mtime = as.POSIXct(character(), tz = "UTC")
  )
  if (nrow(files) == 0) {
    attr(empty, "version") <- attr(files, "version")
    return(empty)
  }

  # Anchored at both ends. The author group excludes ")" so it cannot swallow
  # the version, and the version group requires digits so a name like
  # "x (conflicted copy, bob).gpkg" -- no version -- is not a match rather than
  # a match with a nonsense version.
  pattern <- "^(.*) \\(conflicted copy, ([^)]+) (v[0-9]+)\\)(\\.[^./]*)?$"
  hit <- grepl(pattern, files$path)
  if (!any(hit)) {
    attr(empty, "version") <- attr(files, "version")
    return(empty)
  }

  cf <- files[hit, , drop = FALSE]
  part <- function(i) sub(pattern, paste0("\\", i), cf$path)

  base_path <- paste0(part(1), part(4))
  out <- tibble::tibble(
    path = cf$path,
    base_path = base_path,
    base_present = base_path %in% files$path,
    author = part(2),
    version = part(3),
    size = cf$size,
    checksum = cf$checksum,
    mtime = cf$mtime
  )
  attr(out, "version") <- attr(files, "version")
  out[order(out$base_path, out$version), ]
}

#' Fetch One File From a Mergin Project Without Cloning It
#'
#' Download a single file straight from the server. One measured project was
#' 327 MB and its `.qgs` 2.2 MB, so reading a project file out of a clone
#' costs about 150x what the task needs.
#'
#' @section What is verified:
#'
#' The file's checksum, against what the server reported for that version - not
#' just that something arrived. The download reads in chunks and treats a short
#' read as end-of-file, so a truncated transfer produces a plausible-looking
#' file rather than an error. Checking bytes on disk is the pattern this
#' subsystem already uses in place of trusting an exit code; the checksum
#' is that, one step stronger, and it is free because the file listing already
#' carries it.
#'
#' One exception. A GeoPackage whose change at a version was a geodiff
#' `diff` is stored as diffs and rebuilt by the server on request, so its bytes
#' cannot match the checksum the pushing client computed. For a `.gpkg` or
#' `.sqlite` that fails its checksum, the last change at or before `version` is
#' looked up: if it was a diff, the file is accepted when `PRAGMA
#' integrity_check` is `ok` and every table the change touched holds the
#' previous version's rows plus its inserts minus its deletes, and a message
#' says so. That costs one more download, of the previous version. A change
#' uploaded whole, and any other file type, must match by checksum.
#'
#' @param project Character. `namespace/project`.
#' @param file Character. Path within the project, e.g. `"demo.qgs"`.
#' @param path_out Character. Local destination **file** (not a directory).
#'   Parent directories are created.
#' @param version Character. `"vN"`, or `NULL` (default) for HEAD.
#' @param overwrite Logical. Replace `path_out` if it exists. Default `FALSE` -
#'   a fetched `.qgs` landing on top of a live project file is the expensive
#'   mistake this guards.
#'
#' @return Invisibly, `path_out`.
#'
#' @examples
#' \dontrun{
#' mm_file_get("acme/demo", "demo.qgs",
#'                     fs::path(tempdir(), "demo.qgs"))
#' }
#' @family mergin
#' @export
mm_file_get <- function(project, file, path_out, version = NULL,
                                overwrite = FALSE) {
  chk::chk_string(project)
  chk::chk_string(file)
  chk::chk_string(path_out)
  chk::chk_flag(overwrite)
  # Before the `path_out` check below, not after: otherwise a junk version is
  # reported only once the user has cleared an unrelated "file already exists".
  mm_chk_version(version, allow_null = TRUE)
  if (!grepl("/", project, fixed = TRUE)) {
    stop("project must be 'namespace/project', got: ", project, call. = FALSE)
  }

  path_out <- fs::path_expand(path_out)
  if (fs::file_exists(path_out) && !overwrite) {
    stop("File already exists: ", path_out,
         "\nPass `overwrite = TRUE` to replace it.", call. = FALSE)
  }

  # One listing serves three purposes: it resolves HEAD to a concrete version,
  # it fails early on a path that is not there, and it carries the checksum the
  # download is verified against.
  listing <- mm_files(project, version)
  resolved <- attr(listing, "version")
  hit <- which(listing$path == file)
  if (length(hit) == 0L) {
    stop("File not in ", project, " at ", resolved, ": ", file,
         "\nSee mm_files() for what is there.", call. = FALSE)
  }

  fs::dir_create(fs::path_dir(path_out))
  mm_download_file(project, file, resolved, path_out)

  expected <- listing$checksum[[hit[[1]]]]
  if (!is.na(expected) && nzchar(expected)) {
    got <- digest::digest(file = path_out, algo = "sha1")
    if (!identical(got, expected)) {
      rebuilt <- if (grepl("\\.(gpkg|sqlite)$", file, ignore.case = TRUE)) {
        # The check makes more server calls (up to three reads, then one
        # download when they pass); one failing must refuse the file like any
        # other failed check, never leave it in place.
        tryCatch(
          mm_rebuilt_check(project, file, resolved, path_out),
          error = function(e) {
            list(ok = FALSE, reason = paste("the rebuilt-from-diffs check",
                                            "could not run:",
                                            conditionMessage(e)))
          }
        )
      } else {
        list(ok = FALSE, reason = "not a GeoPackage, so the bytes must match")
      }
      if (!isTRUE(rebuilt$ok)) {
        fs::file_delete(path_out)
        stop("Checksum mismatch for ", file, " @ ", resolved,
             "\n  expected ", expected, "\n  got      ", got,
             "\n  ", rebuilt$reason,
             "\nThe partial file was removed.", call. = FALSE)
      }
      cli::cli_alert_info(paste0(
        "{.path {file}} @ {resolved}: the server rebuilt it from diffs ",
        "(last changed at ", rebuilt$changed, "), so its checksum differs. ",
        "Verified instead: integrity_check ok and row counts match ",
        rebuilt$previous, " plus that changeset."
      ))
    }
  }
  cli::cli_alert_success(
    "Fetched {.path {file}} @ {resolved} -> {.path {path_out}}"
  )
  invisible(as.character(path_out))
}

#' Check a GeoPackage the server rebuilt from diffs
#'
#' The server stores a GeoPackage version whose change carries a geodiff `diff`
#' as the base file plus diffs, and `/v1/project/raw` rebuilds it on request.
#' The rebuilt bytes differ from the file the pushing client checksummed, so
#' the checksum cannot verify it. Measured over the `acme` workspace
#' (2026-11-16): 274 of 575 form GeoPackage fetches failed the checksum, every
#' one at a version whose change was a diff, and each passed
#' `PRAGMA integrity_check` and held exactly its predecessor's rows plus the
#' diff's inserts minus its deletes.
#'
#' So that is the test here. The record of `version` itself is read first:
#' when the file changed there, it says whether as a diff. Only when it did not
#' is the file's history asked for the last change at or before `version`. The
#' history cannot be read first, because the server's history of a path covers
#' it only from its latest add or removal (measured 2026-11-27: a path removed
#' at v110 had a history of that removal alone, and one added again at v161 had
#' nothing before v161, so two of three sampled rebuilt fetches were refused).
#' A change that was not a diff was uploaded
#' whole and must match by checksum, so it is refused. The rows are counted
#' against the version just before the change.
#'
#' The checks run on temporary copies: opening a WAL-mode file read-only
#' creates `-wal` and `-shm` beside it, and nothing may land beside `path_out`.
#'
#' @param project,file,version Character. The fetch that failed its checksum.
#' @param path_out Character. The fetched file.
#' @return List: `ok`, `reason`, `changed` (the version that last changed the
#'   file) and `previous` (the version before it).
#' @keywords internal
mm_rebuilt_check <- function(project, file, version, path_out) {
  no <- function(reason) list(ok = FALSE, reason = reason)
  record <- function(v) {
    mm_py_json(c("changeset", "--project", project, "--version", v),
               paste("the changes of", project, v))
  }
  # The entry for `file` in a version record, and whether it was a diff;
  # NULL when the version did not change the file.
  entry_of <- function(info) {
    for (k in c("added", "updated", "removed")) {
      for (f in info$changes[[k]]) {
        if (identical(f$path, file)) {
          return(list(diff = identical(k, "updated") && !is.null(f$diff)))
        }
      }
    }
    NULL
  }

  info <- record(version)
  hit <- entry_of(info)
  changed <- version
  if (is.null(hit)) {
    hist <- mm_py_json(
      c("file-history", "--project", project, "--path", file),
      paste("the history of", file)
    )
    nums <- vapply(hist, function(h) mm_version_num(h$version),
                   integer(1))
    v_num <- mm_version_num(version)
    at <- which(!is.na(nums) & nums <= v_num)
    if (!length(at)) {
      return(no(paste0("no change to ", file, " at or before ", version,
                       " in its history")))
    }
    changed <- paste0("v", max(nums[at]))
    info <- record(changed)
    hit <- entry_of(info)
    if (is.null(hit)) {
      return(no(paste0("the record of ", changed, " does not name ", file)))
    }
  }
  if (!hit$diff) {
    return(no(paste0(file, " was uploaded whole at ", changed,
                     ", not as a diff, so the bytes must match")))
  }
  previous <- paste0("v", mm_version_num(changed) - 1L)
  summary <- info$changesets[[file]]$summary
  if (!length(summary)) {
    return(no(paste0("the server recorded no changeset summary for ", file,
                     " at ", changed)))
  }

  tmp <- withr::local_tempdir("mm_rebuilt_")
  got <- fs::path(tmp, "fetched.gpkg")
  prev <- fs::path(tmp, "previous.gpkg")
  fs::file_copy(path_out, got)
  mm_download_file(project, file, previous, prev)

  # A table the change created is absent from the previous version: 0 rows.
  count <- function(con, table) {
    if (!DBI::dbExistsTable(con, table)) return(0)
    DBI::dbGetQuery(con, paste0("SELECT count(*) AS n FROM ",
                                DBI::dbQuoteIdentifier(con, table)))$n
  }
  con_got <- DBI::dbConnect(RSQLite::SQLite(), got, synchronous = NULL)
  on.exit(DBI::dbDisconnect(con_got), add = TRUE)
  con_prev <- DBI::dbConnect(RSQLite::SQLite(), prev, synchronous = NULL)
  on.exit(DBI::dbDisconnect(con_prev), add = TRUE)

  integrity <- tryCatch(
    DBI::dbGetQuery(con_got, "PRAGMA integrity_check")[[1]],
    error = function(e) conditionMessage(e)
  )
  if (!identical(integrity, "ok")) {
    return(no(paste0("integrity_check: ", paste(integrity, collapse = "; "))))
  }
  for (s in summary) {
    n_got <- count(con_got, s$table)
    want <- count(con_prev, s$table) + as.numeric(s$insert) -
      as.numeric(s$delete)
    if (!isTRUE(n_got == want)) {
      return(no(paste0("table ", s$table, " holds ", n_got, " rows; ",
                       previous, " plus the ", changed, " changeset gives ",
                       want)))
    }
  }
  list(ok = TRUE, reason = "", changed = changed, previous = previous)
}
