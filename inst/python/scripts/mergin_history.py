"""Emit Mergin project version history or per-version changesets as JSON.

Called by the R wrappers `mm_history()` and `mm_changeset()`.
Reads auth from MERGIN_USERNAME + MERGIN_PASSWORD or MERGIN_AUTH env vars.
"""

import argparse
import json
import os
import shutil
import sqlite3
import sys
import tempfile

from mergin import MerginClient
from pygeodiff import GeoDiff


def build_client() -> MerginClient:
    user = os.environ.get("MERGIN_USERNAME")
    password = os.environ.get("MERGIN_PASSWORD")
    token = os.environ.get("MERGIN_AUTH")
    # The CLI takes its server from MERGIN_URL. Read the same one, or a check
    # made here asks a different server from the one the CLI acted on.
    url = os.environ.get("MERGIN_URL") or None
    if user and password:
        return MerginClient(url=url, login=user, password=password)
    if token:
        return MerginClient(url=url, auth_token=token)
    raise SystemExit(
        "No Mergin auth. Set MERGIN_USERNAME+MERGIN_PASSWORD or MERGIN_AUTH."
    )


def cmd_versions(args: argparse.Namespace) -> None:
    client = build_client()
    versions = client.project_versions(args.project, since=args.since)
    json.dump(versions, sys.stdout, default=str)


def _server_version(client, path: str) -> dict:
    """The server's current version of a local project, asked by its id.

    The id comes from the client's own reading of the metadata. A pull on a
    server with v2 pull asks by id too, so a project renamed on the server is
    still found, and that pull repairs the local name; asked by the stored name
    it would 404 and the copy could never be pulled again. Metadata from a
    client before February 2023 has no id and is asked by name.
    """
    from mergin.common import ClientError
    from mergin.merginproject import MerginProject

    mp = MerginProject(path)
    try:
        key = mp.project_id()
    except ClientError:
        key = mp.project_full_name()
    info = client.project_info(key)
    return {"version": info.get("version"), "asked": key}


def cmd_server_version(args: argparse.Namespace) -> None:
    """Emit the server's current version of a local project as JSON."""
    json.dump(_server_version(build_client(), args.path), sys.stdout)


def cmd_local_changes(args: argparse.Namespace) -> None:
    """Emit a local project's pending changes as JSON, raw and as `sync` sees them.

    `mergin status` prints these as text for a person to read; mm needs counts it
    can trust. Two views, because they differ for an editor:
    `MerginProject.get_push_changes()` is every local change, and `sync` loops
    until the EDITOR-FILTERED set is empty (`get_push_changes_batch()` ->
    `filter_changes()`), so an editor's `.qgs` edit stays in the raw set forever
    and must not be reported as "remaining".

    Computing the changes is what `mergin status` and `mergin push` already do:
    it checkpoints a GeoPackage that has a `-wal`, and leaves one
    `<file>-diff-<uuid>` changeset in `.mergin/` for each GeoPackage it finds
    changed. Those are scratch files the push would regenerate under a new uuid,
    so they are removed here rather than left to accumulate.
    """
    from mergin.editor import filter_changes
    from mergin.merginproject import MerginProject

    def summarise(ch):
        out = {
            k: sorted(f["path"] for f in ch.get(k, []))
            for k in ("added", "updated", "removed")
        }
        out["total"] = sum(len(v) for v in out.values())
        return out

    client = build_client()
    mp = MerginProject(args.path)
    changes = mp.get_push_changes()
    # Taken BEFORE filtering: `filter_changes()` rewrites `changes["updated"]`
    # in place, so a summary read afterwards would report the filtered set as
    # the raw one.
    updated = list(changes.get("updated", []))
    raw = summarise(changes)
    try:
        role = mp.project_role()
        filtered = summarise(filter_changes(client, role, changes))
    finally:
        for f in updated:
            diff = f.get("diff")
            if diff and diff.get("path"):
                diff_file = mp.fpath_meta(diff["path"])
                if os.path.exists(diff_file):
                    os.remove(diff_file)

    # The checksum of each file that will be uploaded WHOLE. The server stores it
    # unchanged, so a version that changed this file with this checksum is this
    # content - the signal `mm_push_verify()` uses to tell its own
    # version from one another device pushed under the same login. A GeoPackage
    # is skipped: it goes up as a diff and its checksum is not comparable.
    checksums = {
        f["path"]: f.get("checksum")
        for k in ("added", "updated")
        for f in changes.get(k, [])
        if not mp.is_versioned_file(f["path"]) and f.get("checksum")
    }

    json.dump(
        {
            "user": client.username(),
            "role": role,
            "raw": raw,
            "filtered": filtered,
            "checksums": checksums,
        },
        sys.stdout,
    )


def cmd_changeset(args: argparse.Namespace) -> None:
    client = build_client()
    # project_version_info wants a project UUID, not a path
    project_id = client.project_info(args.project)["id"]
    info = client.project_version_info(project_id, args.version)
    json.dump(info, sys.stdout, default=str)


def _qi(name: str) -> str:
    """Quote a SQL identifier safely (double any embedded `"`)."""
    return '"' + name.replace('"', '""') + '"'


def extract_table(
    src: str, layer: str, dst: str, key: str | None = None
) -> list[str]:
    """Copy src to dst, drop every GPKG table except `layer`. Return column names.

    If `key` is given, rebuild `layer` with that column as the PRIMARY KEY so
    pygeodiff matches rows on a stable business key instead of the volatile
    sqlite rowid (`fid`). Without this, inserting a row that shifts existing
    rowids causes every subsequent row to appear as "updated".
    """
    shutil.copy(src, dst)
    con = sqlite3.connect(dst)
    cur = con.cursor()
    cur.execute("SELECT table_name FROM gpkg_contents")
    tables = [r[0] for r in cur.fetchall()]
    if layer not in tables:
        con.close()
        raise SystemExit(f"Layer not found in {src}: {layer}")
    for t in tables:
        if t == layer:
            continue
        cur.execute(f"DROP TABLE IF EXISTS {_qi(t)}")
        cur.execute("DELETE FROM gpkg_contents WHERE table_name = ?", (t,))
        cur.execute(
            "DELETE FROM gpkg_geometry_columns WHERE table_name = ?", (t,)
        )

    if key is not None:
        cur.execute(f"PRAGMA table_info({_qi(layer)})")
        schema = cur.fetchall()
        col_names = [r[1] for r in schema]
        if key not in col_names:
            con.close()
            raise SystemExit(
                f"Key column '{key}' not found in {layer} "
                f"(available: {', '.join(col_names)})"
            )
        # Build new table with key as PRIMARY KEY. Drop fid to avoid
        # duplicate-column-as-PK confusion; preserve all other columns/types.
        new_cols = []
        for cid, name, ctype, notnull, dflt, pk in schema:
            if name == "fid":
                continue
            is_key = " PRIMARY KEY" if name == key else ""
            new_cols.append(f"{_qi(name)} {ctype}{is_key}")
        staging = f"{layer}__staging"
        cur.execute(f"CREATE TABLE {_qi(staging)} ({', '.join(new_cols)})")
        keep_cols = [n for _, n, *_ in schema if n != "fid"]
        sel = ", ".join(_qi(c) for c in keep_cols)
        cur.execute(
            f"INSERT INTO {_qi(staging)} ({sel}) "
            f"SELECT {sel} FROM {_qi(layer)}"
        )
        cur.execute(f"DROP TABLE {_qi(layer)}")
        cur.execute(f"ALTER TABLE {_qi(staging)} RENAME TO {_qi(layer)}")

    con.commit()
    cur.execute(f"PRAGMA table_info({_qi(layer)})")
    cols = [r[1] for r in cur.fetchall()]
    con.close()
    return cols


def cmd_ping(args: argparse.Namespace) -> None:
    """Print the Mergin server version. Fails if server unreachable or auth invalid."""
    client = build_client()
    sys.stdout.write(str(client.server_version()))


def cmd_workspaces(args: argparse.Namespace) -> None:
    """Emit the workspaces this account can see, with the role held in each.

    The namespace a project lives under is not derivable from anything in the
    repo, and the server answers a wrong one with HTTP 404 and no hint. This is
    how it becomes derivable WITHOUT a local clone - reading it out of a cloned
    project's .mergin/mergin.json needs the clone that fetching-without-cloning
    exists to avoid.
    """
    client = build_client()
    rows = [
        {"id": w.get("id"), "name": w.get("name"), "role": w.get("role")}
        for w in client.workspaces_list()
    ]
    json.dump(rows, sys.stdout)


def cmd_workspace_usage(args: argparse.Namespace) -> None:
    """Emit a workspace's usage record as JSON, as the server returns it.

    `MerginClient.workspace_usage()` reads `/v1/workspace/<id>/usage`. The
    record carries storage, history and editor counts against their quotas;
    the R wrapper keeps storage.
    """
    client = build_client()
    json.dump(client.workspace_usage(args.id), sys.stdout)


def cmd_projects_list(args: argparse.Namespace) -> None:
    """Emit every project in a workspace as JSON.

    Paginated deliberately. `paginated_projects_list` defaults to 50 per page
    and `acme` holds 12 today, so a single unchecked call works right up
    until it silently drops the 51st project - the kind of truncation that reads
    as "that project must have been deleted".
    """
    client = build_client()
    keep = (
        "name", "namespace", "version", "disk_usage", "updated", "created",
        "permissions", "has_conflict", "id",
    )
    rows = []
    page = 1
    while True:
        resp = client.paginated_projects_list(
            page=page, per_page=100, namespace=args.namespace
        )
        # The client returns either the payload or (payload, ...) depending on
        # version; normalise rather than pin to one shape.
        data = resp[0] if isinstance(resp, tuple) else resp
        items = data.get("projects", [])
        if not items:
            break
        rows.extend([{k: p.get(k) for k in keep} for p in items])
        total = data.get("count")
        if total is not None and len(rows) >= total:
            break
        page += 1
    json.dump(rows, sys.stdout)


def _same_version(asked, resolved) -> bool:
    """Do two version tags name the same version?

    Compared as NUMBERS, not as strings, because the server normalises zero
    padding - measured 2026-09-05, `v018` and `v0018` both come back as `v18`,
    with the correct 58-file listing. A string comparison would refuse data the
    server handled correctly, which is worse than the bug it guards against.
    Anything that does not parse falls back to string equality, so the case this
    exists for (`""` answered with `"v19"`) is still refused.
    """
    try:
        return int(str(asked).lstrip("vV")) == int(str(resolved).lstrip("vV"))
    except (ValueError, AttributeError):
        return asked == resolved


def _project_files(client, project: str, version):
    """Files in a project at `version`, or at HEAD when version is None.

    Returns (version, files). Kept separate because `download-file` needs the
    same lookup to decide whether the path it was given exists.

    `project_info` answers this at ANY version and takes the project **path**
    (see its `project_path_or_id` / `version` signature). That matters twice.

    It is not `project_version_info`, which 404s here because it wants a project
    UUID - and resolving the id, which is what `cmd_changeset` above does
    and the obvious repair, fixes the 404 into a **silent wrong answer**. That
    endpoint answers a different question: it returns the version *record*, with
    no `files` key at all on this server, so a `changes.added` fallback yields
    the files ADDED in that version rather than the ones present at it. Measured
    2026-09-05: 100 files for `river_survey` v112 where the truth is
    1028, and 0 for `demo` v18 where the truth is 58. A short listing
    reads as "the project held nothing then"; the 404 at least said so loudly.

    So `cmd_changeset` keeps its id lookup and this does not grow one. The two
    are asking different questions, and making them "consistent" would be wrong.
    """
    # One call either way. HEAD is not special-cased: `version=None` is simply
    # the argument the endpoint will not accept.
    info = (
        client.project_info(project)
        if version is None
        else client.project_info(project, version=version)
    )
    resolved = info.get("version")
    # `?version=` being honoured is the assumption this whole function rests on,
    # and a request that is ignored comes back as a perfectly good HEAD listing.
    # So the echo is asserted: a silent substitution is made loud rather than
    # returned under a pinned label. It is NOT argument validation - that is
    # `mm_files()`'s job, before the call is made.
    #
    # There is a live instance of the substitution, and it is client-side rather
    # than server-side: `MerginClient.project_info` guards with `if version:`,
    # so the EMPTY STRING is falsy, no param is sent, and the answer is HEAD.
    # A pin read from a blank cell would come back as "whatever is current".
    if version is not None and not _same_version(version, resolved):
        raise SystemExit(
            f"Asked {project} for {version!r} and the server answered "
            f"{resolved!r}. Refusing to return that listing under the "
            f"requested version."
        )
    # `.get("files", [])` would turn a payload that lost the key into a silent
    # zero-file listing under a pinned label - the same observable as the bug
    # being fixed, by a different route. Measured 2026-09-05, the key is present
    # at every version probed INCLUDING `v0`, where it is an empty list - so an
    # empty listing and a missing one are distinguishable, and refusing the
    # second cannot false-refuse the first.
    if "files" not in info:
        raise SystemExit(
            f"{project} at {resolved} returned no `files` key. Refusing to "
            f"report that as an empty project."
        )
    return resolved, info["files"]


def cmd_collaborators(args: argparse.Namespace) -> None:
    """Emit a project's access lists as JSON, as the client returns them.

    `project_user_permissions()` gives `owners`, `writers` and `readers`, and
    `editors` on a server with that role (2024.4.0 or later). A role's list
    also holds everyone above it; the R wrapper keeps each user's highest.
    `mergin share` prints the same lists as text, but a failed login there
    prints one line and exits 0, which read as "no collaborators". Here any
    failure raises and exits non-zero.
    """
    client = build_client()
    json.dump(client.project_user_permissions(args.project), sys.stdout)


def cmd_project_files(args: argparse.Namespace) -> None:
    """Emit a project's file list, so a caller can decide what is worth fetching."""
    client = build_client()
    version, files = _project_files(client, args.project, args.version)
    keep = ("path", "size", "checksum", "mtime")
    json.dump(
        {
            "version": version,
            "files": [{k: f.get(k) for k in keep} for f in files],
        },
        sys.stdout,
        default=str,
    )


def cmd_download_file(args: argparse.Namespace) -> None:
    """Download a single file at a given version via the /v1/project/raw endpoint.

    Works without a local MerginProject scaffold (unlike the CLI's
    `mergin download-file`, which requires cwd to be a mergin-initialised dir).
    """
    from mergin.common import CHUNK_SIZE

    client = build_client()
    # Does the path exist AT THE REQUESTED VERSION? This used to ask HEAD
    # regardless, so fetching a file that had since been deleted failed with an
    # error about mm_diff - true of the only caller at the time, and
    # wrong for a general fetch.
    version, files = _project_files(client, args.project, args.version)
    size = None
    for f in files:
        if f["path"] == args.path:
            size = f["size"]
            break
    if size is None:
        available = ", ".join(sorted(f["path"] for f in files)[:8])
        raise SystemExit(
            f"File '{args.path}' not found in project {args.project} "
            f"at {version}. Present there: {available}"
        )
    # Chunk sizes between versions can differ from HEAD size, so rely on the
    # server returning a short read to signal EOF rather than trusting `size`.
    os.makedirs(os.path.dirname(os.path.abspath(args.dest)) or ".", exist_ok=True)
    with open(args.dest, "wb") as fh:
        part = 0
        max_parts = 10_000  # safety cap: ~1 TB at CHUNK_SIZE=100MB
        while part < max_parts:
            start = part * CHUNK_SIZE
            end = start + CHUNK_SIZE - 1
            resp = client.get(
                f"/v1/project/raw/{args.project}",
                data={
                    "file": args.path,
                    # The RESOLVED version, not `args.version`, which is None
                    # when `--version` is omitted and urlencodes to the literal
                    # string "None" - which the server's `^$|^v\d+$` rejects.
                    "version": version,
                    "diff": False,
                },
                headers={"Range": f"bytes={start}-{end}"},
            )
            if resp.status not in (200, 206):
                raise SystemExit(
                    f"HTTP {resp.status} fetching {args.path} @ {version}"
                )
            chunk = resp.read()
            if not chunk:
                break
            fh.write(chunk)
            # Status 200 = non-ranged single response. Short read on a 206
            # means we hit EOF within this chunk.
            if resp.status == 200 or len(chunk) < CHUNK_SIZE:
                break
            part += 1
        else:
            raise SystemExit(
                f"Download of {args.path} exceeded {max_parts} chunks — aborting"
            )
    print(args.dest)


def cmd_file_history(args: argparse.Namespace) -> None:
    """Emit every version that changed one file, and whether the change was a diff.

    `mm_file_get()` needs this when a fetched GeoPackage fails its
    checksum. The server rebuilds a version whose change carries a
    geodiff `diff` from the base file and the diffs, so its bytes cannot match
    the checksum the pushing client computed - and at a version where the file
    did not change, the version record says nothing about it, so the last
    change at or before that version has to be found here.
    """
    client = build_client()
    info = client.project_file_history_info(args.project, args.path)
    rows = [
        {"version": v, "change": e.get("change"), "diff": bool(e.get("diff"))}
        for v, e in (info.get("history") or {}).items()
    ]
    json.dump(rows, sys.stdout)


def cmd_diff_local(args: argparse.Namespace) -> None:
    old_t = tempfile.mktemp(suffix=".gpkg")
    new_t = tempfile.mktemp(suffix=".gpkg")
    try:
        cols_old = extract_table(args.old_file, args.layer, old_t, key=args.key)
        cols_new = extract_table(args.new_file, args.layer, new_t, key=args.key)
        # Use new schema's column names; fall back to old if lengths disagree
        cols = cols_new if len(cols_new) >= len(cols_old) else cols_old

        gd = GeoDiff()
        cs = tempfile.mktemp(suffix=".diff")
        gd.create_changeset(old_t, new_t, cs)
        out_json = tempfile.mktemp(suffix=".json")
        gd.list_changes(cs, out_json)
        with open(out_json) as fh:
            data = json.load(fh)

        # inject column names so R doesn't need sqlite access
        for entry in data.get("geodiff", []):
            for ch in entry.get("changes", []):
                idx = ch.get("column")
                if isinstance(idx, int) and 0 <= idx < len(cols):
                    ch["column_name"] = cols[idx]
        json.dump(data, sys.stdout, default=str)
    finally:
        for p in (old_t, new_t):
            if os.path.exists(p):
                os.remove(p)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_v = sub.add_parser("versions", help="List all project versions")
    p_v.add_argument("--project", required=True)
    p_v.add_argument("--since", type=int, default=1)
    p_v.set_defaults(func=cmd_versions)

    p_lc = sub.add_parser(
        "local-changes", help="Pending local changes of a project directory"
    )
    p_lc.add_argument("--path", required=True)
    p_lc.set_defaults(func=cmd_local_changes)

    p_sv = sub.add_parser(
        "server-version", help="Server's current version of a local project"
    )
    p_sv.add_argument("--path", required=True)
    p_sv.set_defaults(func=cmd_server_version)

    p_c = sub.add_parser("changeset", help="Per-file changes at a version")
    p_c.add_argument("--project", required=True)
    p_c.add_argument("--version", required=True)
    p_c.set_defaults(func=cmd_changeset)

    p_p = sub.add_parser("ping", help="Check server reachability (no project)")
    p_p.set_defaults(func=cmd_ping)

    p_w = sub.add_parser("workspaces", help="Workspaces this account can see")
    p_w.set_defaults(func=cmd_workspaces)

    p_wu = sub.add_parser("workspace-usage", help="A workspace's usage")
    p_wu.add_argument("--id", required=True, type=int)
    p_wu.set_defaults(func=cmd_workspace_usage)

    p_pl = sub.add_parser("projects-list", help="Projects in a workspace")
    p_pl.add_argument("--namespace", required=True)
    p_pl.set_defaults(func=cmd_projects_list)

    p_co = sub.add_parser("collaborators", help="A project's access lists")
    p_co.add_argument("--project", required=True)
    p_co.set_defaults(func=cmd_collaborators)

    p_pf = sub.add_parser("project-files", help="Files in a project")
    p_pf.add_argument("--project", required=True)
    p_pf.add_argument("--version", default=None)
    p_pf.set_defaults(func=cmd_project_files)

    p_dl = sub.add_parser(
        "download-file", help="Download a single file at a given version"
    )
    p_dl.add_argument("--project", required=True)
    p_dl.add_argument("--path", required=True)
    p_dl.add_argument("--version", default=None)
    p_dl.add_argument("--dest", required=True)
    p_dl.set_defaults(func=cmd_download_file)

    p_fh = sub.add_parser("file-history", help="Versions that changed a file")
    p_fh.add_argument("--project", required=True)
    p_fh.add_argument("--path", required=True)
    p_fh.set_defaults(func=cmd_file_history)

    p_d = sub.add_parser(
        "diff-local",
        help="Row-level diff of one layer between two local GPKGs",
    )
    p_d.add_argument("--old-file", required=True)
    p_d.add_argument("--new-file", required=True)
    p_d.add_argument("--layer", required=True)
    p_d.add_argument(
        "--key",
        default=None,
        help="Column to use as stable PRIMARY KEY (defaults to sqlite fid)",
    )
    p_d.set_defaults(func=cmd_diff_local)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
