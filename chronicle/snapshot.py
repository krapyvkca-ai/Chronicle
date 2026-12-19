"""Read historical trees and blobs by object ID, without a checkout."""

import os
from pathlib import Path

from .diff import rows
from .git import GitError, display


class Snapshot:
    def __init__(self, repo, commit):
        self.repo = repo
        self.commit = commit
        self.stack = [(b"", commit)]
        self.entries = []
        self.selected = None

    def folder(self, index=None):
        if index == -1 and len(self.stack) > 1:
            self.stack.pop()
        elif index is not None:
            mode, oid, name = self.entries[index]
            if mode != b"040000":
                raise GitError("Select a directory.")
            self.stack.append((name, oid))
        raw = self.repo.git("ls-tree", "-z", self.stack[-1][1])
        self.entries = []
        self.selected = None
        for item in raw.split(b"\0"):
            if item:
                meta, name = item.split(b"\t", 1)
                mode, _, oid = meta.split()
                self.entries.append((mode, oid, name))
        self.entries.sort(key=lambda entry: entry[0] != b"040000")
        return dict(commit=self.commit, path="/".join(display(name) for name, _ in self.stack),
                    entries=[dict(name=display(name), folder=mode == b"040000")
                             for mode, _, name in self.entries])

    def file(self, index):
        mode, oid, name = self.entries[index]
        if mode not in (b"100644", b"100755"):
            raise GitError("Preview supports regular files only.")
        self.selected = (oid, name)
        if int(self.repo.git("cat-file", "-s", oid)) > 1_000_000:
            return dict(name=display(name), note="Over 1 MB. Export to inspect this file.")
        data = self.repo.git("cat-file", "blob", oid)
        if b"\0" in data:
            return dict(name=display(name), note="Binary file. Export to inspect this file.")
        return dict(name=display(name), text=data.decode("utf-8", "replace"))

    def compare(self):
        oid, name = self.selected
        path = self.repo.root.joinpath(*(os.fsdecode(n) for n, _ in self.stack[1:]), os.fsdecode(name))
        if path.resolve() != path or not path.is_file():
            raise GitError("No regular working file at this path.")
        if path.stat().st_size > 1_000_000 or int(self.repo.git("cat-file", "-s", oid)) > 1_000_000:
            raise GitError("Comparison is limited to 1 MB per file.")
        data = self.repo.git("cat-file", "blob", oid)
        patch = self.repo.git("diff", "--no-index", "--no-ext-diff", "--no-textconv",
                              "--no-color", "--", "-", path, data=data, allow=(1,))
        return rows(patch)

    def export(self, folder, archive):
        destination = Path(folder).resolve(strict=True)
        if (not destination.is_dir() or destination.is_relative_to(self.repo.root)
                or destination.is_relative_to(self.repo.git_dir) or ".git" in destination.parts):
            raise GitError("Choose a folder outside the repository.")
        if archive:
            name = f"snapshot-{self.commit[:12]}.zip"
            args = ["archive", "--format=zip", self.commit]
        else:
            oid, raw = self.selected
            name = os.fsdecode(raw)
            if name in ("", ".", "..", ".git") or Path(name).name != name:
                raise GitError("Unsafe export name.")
            args = ["cat-file", "blob", oid]
        target = destination / name
        with target.open("xb") as stream:
            try:
                self.repo.run(*args, output=stream)
            except Exception:
                target.unlink(missing_ok=True)
                raise
