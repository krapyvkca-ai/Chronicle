"""Conservative editor for regular, UTF-8 text conflicts."""

import os
import re
import tempfile

from .git import GitError

LIMIT = 1_000_000
MARKERS = re.compile(r"^(?:<{7}|={7}|>{7}|\|{7})(?: |$)", re.M)


def text(raw):
    if len(raw) > LIMIT or b"\0" in raw or b"\r" in raw:
        raise GitError("Merge Studio supports LF text files up to 1 MB. Use an external editor.")
    try:
        return raw.decode()
    except UnicodeDecodeError as exc:
        raise GitError("Merge Studio requires UTF-8 text.") from exc


def inspect(repo, entry):
    if entry.code != "U":
        raise GitError("Select a conflicted file.")
    path = repo.root / os.fsdecode(entry.path)
    index = repo.git("ls-files", "--unmerged", "-z", "--", entry.path)
    versions = {}
    for record in index.split(b"\0"):
        if record:
            mode, oid, stage = record.split(b"\t", 1)[0].split()
            if mode not in (b"100644", b"100755"):
                raise GitError("Symbolic link and submodule conflicts require an external editor.")
            versions[int(stage)] = (mode, oid)
    if set(versions) not in ({1, 2, 3}, {2, 3}) or len({v[0] for v in versions.values()}) != 1:
        raise GitError("Delete, rename and mode conflicts require external resolution.")
    if path.resolve() != path or not path.is_file() or path.stat().st_size > LIMIT:
        raise GitError("Unsafe, missing or oversized worktree file.")
    view = dict(base="", addedBoth=1 not in versions)
    for i, (_, oid) in versions.items():
        key = ("base", "local", "incoming")[i-1]
        if int(repo.git("cat-file", "-s", oid)) > LIMIT:
            raise GitError("Conflict exceeds the 1 MB limit.")
        view[key] = text(repo.git("cat-file", "blob", oid))
    view["result"] = text(path.read_bytes())
    if not re.search(r"^<<<<<<< ", view["result"], re.M):
        raise GitError("Standard conflict markers not found. Review the file and stage it in Changes.")
    return view, (path, index, view["result"], path.stat().st_mode)


def save(repo, entry, snapshot, result):
    if not snapshot or inspect(repo, entry)[1] != snapshot:
        raise GitError("Conflict changed externally. Reload it before saving.")
    if MARKERS.search(result):
        raise GitError("Remove all conflict markers before staging.")
    path, _, _, mode = snapshot
    data = text(result.encode()).encode()
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as stream:
        temp = stream.name
        try:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
            os.fchmod(stream.fileno(), mode & 0o777)
            os.replace(temp, path)
        finally:
            if os.path.exists(temp):
                os.unlink(temp)
    try:
        repo.stage(entry)
    except GitError as error:
        raise GitError("Saved to the working tree. Staging failed. " + str(error)) from error
