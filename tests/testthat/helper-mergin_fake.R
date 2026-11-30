# A fake Mergin, end to end and offline.
#
# Two executables share one JSON state file named by $FAKE_MERGIN_STATE:
# a fake `mergin` CLI (push, sync, pull, status, remove, share-add) and a fake
# helper python (local-changes, versions, changeset, collaborators,
# projects-list). `mm_bin` and `mm_py_bin` are mocked to point at them, so
# every CLI wrapper runs its real code - runner, log slicing, verification -
# with no mergin-client installed.
#
# The CLI's exit-0 failure strings are the client's own: `Error: ` (cli.py),
# `Invalid project directory (...)`, `Unhandled exception!`, `Cancelling...`,
# `Unable to log in: ...`, and the log lines `--- push finish failed!`,
# `--- push finished - new project version vN`,
# `--- pull finished -- at version vN`.
#
# State:
#   user, role       the login the server reports, and its project role
#   pending          local paths not yet on the server (added files)
#   server           list of versions: name, author, paths
#   push, sync, pull, status, remove, share_add
#                    scenario names, see the scripts below
#   projects         `namespace/name` of every project on the server
#   access           owners, writers, editors (absent on a server without
#                    editor support) and readers, as usernames
#   phone_after      sync: a phone pushes once the sync has finished
#   phone_between    sync: a phone pushes before the second batch's pull

fake_mergin_common <- c(
  'state_path <- Sys.getenv("FAKE_MERGIN_STATE")',
  "st <- jsonlite::fromJSON(state_path, simplifyVector = FALSE)",
  'save <- function() jsonlite::write_json(st, state_path, auto_unbox = TRUE, null = "null")',
  "chr <- function(x) as.character(unlist(x))",
  "srv_num <- function() length(st$server)",
  'add_version <- function(author, paths, ck = paste0("c_", paths)) {',
  '  v <- paste0("v", srv_num() + 1L)',
  "  st$server[[length(st$server) + 1L]] <<- list(name = v, author = author, paths = as.list(paths), checksums = as.list(ck))",
  "  v",
  "}"
)

fake_mergin_cli <- c(
  fake_mergin_common,
  "cmd <- commandArgs(TRUE)[1]",
  'log <- file.path(".mergin", "client-log.txt")',
  'say_log <- function(x) cat(paste0("2026-11-19 INFO ", x, "\\n"), file = log, append = TRUE)',
  'meta_path <- file.path(".mergin", "mergin.json")',
  "# remove and share-add run outside a project, where there is no metadata.",
  "meta <- if (file.exists(meta_path)) jsonlite::fromJSON(meta_path, simplifyVector = FALSE)",
  'login_failed <- function() cat("Unable to log in: Invalid username or password\\n")',
  "set_local <- function(v) { meta$version <<- v; jsonlite::write_json(meta, meta_path, auto_unbox = TRUE) }",
  'local_num <- function() as.integer(sub("^v", "", meta$version))',
  "pull <- function() {",
  "  if (srv_num() > local_num()) {",
  "    for (i in seq_len(srv_num())[seq_len(srv_num()) > local_num()]) {",
  '      for (p in chr(st$server[[i]]$paths)) if (!(p %in% chr(st$pending))) writeLines("x", p)',
  "    }",
  "    if (isTRUE(st$conflict_on_pull)) {",
  '      cp <- "form_x (conflicted copy, me v3).gpkg"; writeLines("x", cp)',
  "      st$pending <<- c(chr(st$pending), cp); st$conflict_on_pull <<- FALSE",
  "    }",
  '    set_local(paste0("v", srv_num()))',
  '    say_log(paste0("--- pull finished -- at version v", srv_num()))',
  '  } else say_log("--- pull - nothing to do (already at server version)")',
  "}",
  "push_batch <- function() {",
  "  pend <- chr(st$pending)",
  '  if (!length(pend)) { say_log("--- push ns/p - nothing to do"); return(FALSE) }',
  "  batch <- utils::head(pend, 100)",
  "  v <- add_version(st$user, batch)",
  "  st$pending <<- as.list(setdiff(pend, batch))",
  "  set_local(v)",
  '  say_log(paste0("--- push finished - new project version ", v))',
  "  TRUE",
  "}",
  'if (cmd == "push") {',
  "  mode <- st$push",
  '  say_log("--- start push ns/p")',
  '  if (mode == "ok") { push_batch(); cat("Done\\n") }',
  '  if (mode == "error") { say_log("--- push finish failed!"); cat("Error: Detail: upload failed\\nHTTP Error: 500\\n") }',
  '  if (mode == "silent") cat("Done\\n")',
  '  if (mode == "landed_nolog") { pend <- chr(st$pending); add_version(st$user, utils::head(pend, 100)); cat("Done\\n") }',
  '  if (mode == "other_pushed") { add_version("phone", "photo_9.jpg"); cat("Done\\n") }',
  '  if (mode == "stale_log") cat("Done\\n")',
  '  if (mode == "apply_failed") {',
  "    pend <- chr(st$pending); v <- add_version(st$user, utils::head(pend, 100)); set_local(v)",
  '    say_log("Failed to apply push changes: disk full"); say_log("--- push aborted")',
  '    cat("Error: Detail: Failed to apply push changes: disk full\\n")',
  "  }",
  '  if (mode == "landed_crash") {',
  '    pend <- chr(st$pending); add_version(st$user, utils::head(pend, 100)); save(); quit(status = 139)',
  '  }',
  '  if (mode == "applied_crash") {',
  '    pend <- chr(st$pending); v <- add_version(st$user, utils::head(pend, 100)); set_local(v); save(); quit(status = 139)',
  '  }',
  '  if (mode == "phone_same_login") {',
  '    pend <- chr(st$pending); add_version(st$user, pend[1], paste0("phone_", pend[1])); cat("Done\\n")',
  "  }",
  "}",
  'if (cmd == "pull") {',
  '  mode <- st$pull %||% "ok"',
  '  if (mode == "ok") {',
  '    if (srv_num() > local_num()) { pull(); cat("Done\\n") }',
  '    else cat("Project is up to date\\n")',
  "  }",
  '  if (mode == "error") { say_log("--- pull aborted"); cat("Error: Detail: HTTP Error: 500\\n") }',
  '  if (mode == "login") login_failed()',
  '  if (mode == "invalid") cat("Invalid project directory (missing mergin.json)\\n")',
  '  if (mode == "unhandled") cat("Unhandled exception!\\nTraceback...\\n")',
  '  if (mode == "cancel") cat("Cancelling...\\n")',
  '  if (mode == "silent") cat("Done\\n")',
  '  if (mode == "crash") { save(); quit(status = 139) }',
  '  if (mode == "token") cat("Detail: Auth token error: token expired\\n")',
  '  if (mode == "nolog") { set_local(paste0("v", srv_num())); cat("Done\\n") }',
  '  if (mode == "unfinished") {',
  '    dir.create(file.path(".mergin", "unfinished_pull")); set_local(paste0("v", srv_num()))',
  '    say_log("--- failed to complete pull -- project left in the unfinished pull state"); cat("Done\\n")',
  "  }",
  "}",
  'if (cmd == "status") {',
  '  mode <- st$status %||% "ok"',
  '  if (mode == "ok") {',
  '    cat("### Server changes:\\n", "### Local changes:\\n", sep = "")',
  '    if (length(st$pending)) cat(paste0("+ ", chr(st$pending), "\\n"), sep = "")',
  '    cat("### Local changes summary ###\\n")',
  "  }",
  '  if (mode == "error") cat("Error: Detail: HTTP Error: 404\\n")',
  '  if (mode == "login") login_failed()',
  '  if (mode == "invalid") cat("Invalid project directory (missing mergin.json)\\n")',
  '  if (mode == "unhandled") cat("Unhandled exception!\\nTraceback...\\n")',
  '  if (mode == "silent") invisible()',
  "}",
  'if (cmd == "remove") {',
  '  mode <- st$remove %||% "ok"; name <- commandArgs(TRUE)[2]',
  '  if (mode == "ok") { st$projects <- as.list(setdiff(chr(st$projects), name)); cat("Remote project removed\\n") }',
  '  if (mode == "error") cat("Error: Detail: HTTP Error: 404\\n")',
  '  if (mode == "login") login_failed()',
  '  if (mode == "silent") cat("Remote project removed\\n")',
  '  if (mode == "unhandled") cat("Unhandled exception!\\nTraceback...\\n")',
  '  if (mode == "missing_auth") cat("Missing authorization data.\\nEither set environment variables\\n")',
  "}",
  'if (cmd == "share-add") {',
  '  mode <- st$share_add %||% "ok"; a <- commandArgs(TRUE)',
  '  user <- a[3]; role <- a[match("--permissions", a) + 1L]',
  "  # As add_user_permissions_to_project(): a role carries every lower list.",
  '  if (mode == "ok") {',
  '    lists <- list(owner = c("owners", "writers", "editors", "readers"),',
  '                  writer = c("writers", "editors", "readers"),',
  '                  editor = c("editors", "readers"), reader = "readers")[[role]]',
  "    for (k in lists) {",
  '      if (k == "editors" && is.null(st$access$editors)) next',
  "      st$access[[k]] <- as.list(union(chr(st$access[[k]]), user))",
  "    }",
  "  }",
  '  if (mode == "login") login_failed()',
  '  if (mode == "traceback") {',
  '    cat("Traceback (most recent call last):\\n",',
  '        "mergin.common.ClientError: Unsupported permission level\\n", sep = "", file = stderr())',
  "    quit(status = 1)",
  "  }",
  '  if (mode == "silent") invisible()',
  "}",
  'if (cmd == "sync") {',
  "  mode <- st$sync",
  '  if (mode == "login") login_failed()',
  '  if (mode == "error") cat("Error: Detail: Project is in unfinished pull state\\n")',
  '  if (mode == "invalid") cat("Invalid project directory (missing mergin.json)\\n")',
  '  if (mode == "unhandled") cat("Unhandled exception!\\nTraceback...\\n")',
  '  if (mode == "cancel") cat("Cancelling...\\n")',
  '  if (mode == "silent") invisible()',
  '  if (mode == "landed_crash") {',
  '    pend <- chr(st$pending); add_version(st$user, utils::head(pend, 100)); save(); quit(status = 139)',
  '  }',
  '  if (mode == "applied_crash") {',
  '    pend <- chr(st$pending); v <- add_version(st$user, utils::head(pend, 100)); set_local(v); save(); quit(status = 139)',
  '  }',
  '  if (mode == "unfinished_pull") {',
  '    v <- add_version("phone", "photo_3.jpg"); dir.create(file.path(".mergin", "unfinished_pull")); set_local(v)',
  '    say_log("--- failed to complete pull -- project left in the unfinished pull state")',
  '    cat("Error: Detail: Project is in unfinished pull state. Please resolve unfinished pull and try again.\\n")',
  '  }',
  '  if (mode == "landed_error") {',
  "    pend <- chr(st$pending); add_version(st$user, utils::head(pend, 100))",
  '    cat("Error: Detail: HTTP Error: 504\\n")',
  "  }",
  '  if (mode == "apply_failed") {',
  "    pend <- chr(st$pending); v <- add_version(st$user, utils::head(pend, 100)); set_local(v)",
  "    st$pending <- as.list(setdiff(pend, utils::head(pend, 100)))",
  '    say_log("Failed to apply push changes: disk full")',
  '    cat("Error: Detail: Failed to apply push changes: disk full\\n")',
  "  }",
  '  if (mode %in% c("ok", "stops_early")) {',
  "    batches <- 0L",
  "    repeat {",
  '      if (batches == 1L && isTRUE(st$phone_between)) { add_version("phone", "photo_1.jpg"); st$phone_between <- FALSE }',
  "      pull()",
  "      if (!push_batch()) break",
  "      batches <- batches + 1L",
  '      cat("\\nStarting upload\\n")',
  '      if (mode == "stops_early") break',
  "    }",
  '    if (isTRUE(st$phone_after)) add_version("phone", "photo_2.jpg")',
  '    cat("\\nProject synced successfully\\n")',
  "  }",
  "}",
  "save()"
)

fake_mergin_py <- c(
  fake_mergin_common,
  "a <- commandArgs(TRUE)",
  "cmd <- a[2]",
  "opt <- function(name) { i <- match(name, a); if (is.na(i)) NULL else a[i + 1L] }",
  'if (isTRUE(st$helper_404) && cmd %in% c("versions", "changeset")) {',
  '  cat("mergin.common.ClientError: Detail: Project not found\\nHTTP Error: 404\\n", file = stderr()); quit(status = 1)',
  "}",
  'down_cmds <- c("versions", "changeset", "collaborators", "projects-list", "server-version")',
  "if (isTRUE(st$helper_down) && cmd %in% down_cmds) {",
  '  cat("ConnectionError: server unreachable\\n", file = stderr()); quit(status = 1)',
  "}",
  "side <- function(p) list(added = as.list(p), updated = list(), removed = list(), total = length(p))",
  'if (cmd == "local-changes") {',
  "  p <- chr(st$pending)",
  '  ck <- if (length(p)) stats::setNames(as.list(paste0("c_", p)), p) else structure(list(), names = character(0))',
  "  cat(jsonlite::toJSON(list(user = st$user, role = st$role, raw = side(p), filtered = side(p), checksums = ck), auto_unbox = TRUE))",
  "}",
  'if (cmd == "versions") {',
  '  since <- as.integer(opt("--since") %||% 1L)',
  "  rows <- lapply(st$server, function(v) list(name = v$name, author = v$author))",
  '  keep <- vapply(rows, function(r) as.integer(sub("^v", "", r$name)) >= since, logical(1))',
  "  cat(jsonlite::toJSON(rows[keep], auto_unbox = TRUE))",
  "}",
  'if (cmd == "server-version") cat(jsonlite::toJSON(list(version = paste0("v", srv_num())), auto_unbox = TRUE))',
  'if (cmd == "collaborators") {',
  "  cat(jsonlite::toJSON(lapply(st$access, function(x) as.list(chr(x))), auto_unbox = TRUE))",
  "}",
  'if (cmd == "projects-list") {',
  '  ns <- opt("--namespace"); p <- chr(st$projects); p <- p[startsWith(p, paste0(ns, "/"))]',
  '  rows <- lapply(p, function(x) list(name = sub("^[^/]+/", "", x), namespace = ns, version = "v1"))',
  "  cat(jsonlite::toJSON(rows, auto_unbox = TRUE))",
  "}",
  'if (cmd == "changeset") {',
  '  v <- opt("--version")',
  "  hit <- Filter(function(x) identical(x$name, v), st$server)[[1]]",
  "  ck <- chr(hit$checksums); pp <- chr(hit$paths)",
  '  f <- function(p, c = NULL) list(path = p, size = 1, checksum = c, mtime = "2026-11-19T00:00:00Z")',
  "  files <- lapply(seq_along(pp), function(i) f(pp[i], if (length(ck)) ck[i] else NULL))",
  "  # `diffs`: paths this version updated as a geodiff, each with its summary.",
  '  upd <- lapply(hit$diffs, function(d) c(f(d$path), list(diff = list(path = paste0(d$path, "-diff"), size = 1))))',
  "  cs <- lapply(hit$diffs, function(d) list(summary = d$summary))",
  "  names(cs) <- vapply(hit$diffs, function(d) d$path, character(1))",
  '  rec <- list(name = v, author = hit$author, created = hit$created %||% "2026-11-19T00:00:00Z",',
  "              user_agent = hit$user_agent,",
  "              changes = list(added = files, updated = upd, removed = list()),",
  "              changesets = if (length(cs)) cs else structure(list(), names = character(0)))",
  "  cat(jsonlite::toJSON(Filter(Negate(is.null), rec), auto_unbox = TRUE))",
  "}"
)

write_fake_exe <- function(lines, env) {
  f <- withr::local_tempfile(fileext = ".R", .local_envir = env)
  writeLines(c(paste0("#!", file.path(R.home("bin"), "Rscript")),
               "`%||%` <- function(a, b) if (is.null(a)) b else a",
               lines), f)
  Sys.chmod(f, "0755")
  f
}

#' A local project and a fake server, wired into mm's functions
#'
#' @param n_pending Number of local files not yet on the server.
#' @param server_versions Number of versions already on the server (all by
#'   "me"); the local copy is at the last.
#' @param local_version Integer. The version the local copy is at; defaults to
#'   the last server version.
#' @param ... Further state fields (`push`, `sync`, `pull`, `access`, ...).
#' @return List: `path` (project dir), `state` (state file), `read()`.
local_fake_mergin <- function(n_pending = 0, server_versions = 1, ...,
                              local_version = server_versions,
                              env = parent.frame()) {
  root <- withr::local_tempdir(.local_envir = env)
  path <- file.path(root, "proj")
  dir.create(file.path(path, ".mergin"), recursive = TRUE)
  pending <- if (n_pending) sprintf("f%03d.txt", seq_len(n_pending)) else character()
  for (p in pending) writeLines("x", file.path(path, p))
  server <- lapply(seq_len(server_versions), function(i) {
    list(name = paste0("v", i), author = "me", paths = list(paste0("base", i)))
  })
  state <- list(user = "me", role = "writer", pending = as.list(pending),
                server = server, push = "ok", sync = "ok",
                projects = list("ns/p"),
                access = list(owners = list("me"), writers = list("me"),
                              editors = list("me"), readers = list("me")))
  # Replace top-level fields whole: modifyList() would merge a test's
  # `access` into the default one instead of replacing it.
  extra <- list(...)
  state[names(extra)] <- extra
  state_file <- file.path(root, "state.json")
  jsonlite::write_json(state, state_file, auto_unbox = TRUE)
  jsonlite::write_json(
    list(name = "p", namespace = "ns", version = paste0("v", local_version)),
    file.path(path, ".mergin", "mergin.json"), auto_unbox = TRUE
  )
  writeLines("2026-11-01 INFO --- push finished - new project version v99",
             file.path(path, ".mergin", "client-log.txt"))

  cli <- write_fake_exe(fake_mergin_cli, env)
  py <- write_fake_exe(fake_mergin_py, env)
  withr::local_envvar(FAKE_MERGIN_STATE = state_file, MERGIN_USERNAME = "me",
                      MERGIN_PASSWORD = "pw", .local_envir = env)
  testthat::local_mocked_bindings(
    mm_bin = function() cli,
    mm_py_bin = function() py,
    .package = "mm", .env = env
  )
  list(
    path = path, state = state_file,
    read = function() jsonlite::fromJSON(state_file, simplifyVector = FALSE)
  )
}
