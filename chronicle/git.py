"""Local Git plumbing. Never run on the GUI thread."""

import os
import subprocess
from pathlib import Path

from .models import Commit, File, display


class GitError(Exception):
    pass


def decode(data: bytes) -> str:
    return data.decode("utf-8", "replace")


def without_lf(data: bytes) -> bytes:
    return data.removesuffix(b"\n")


class Repository:
    def __init__(self, folder, initialize=False):
        self.root = Path(folder).resolve(strict=True)
        if not self.root.is_dir():
            raise GitError("Select a directory.")
        if initialize:
            if (self.root / ".git").exists() or self.run(
                "rev-parse", "--git-dir", allow=(128,)
            ).returncode == 0:
                raise GitError("This folder already belongs to a repository. Open it instead.")
            self.git("init", "-b", "main")
        raw = without_lf(self.git("rev-parse", "--show-toplevel"))
        self.root = Path(os.fsdecode(raw))

    def run(self, *args, allow=(), data=None):
        env = os.environ.copy()
        for key in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR",
                    "GIT_OBJECT_DIRECTORY", "GIT_NAMESPACE", "GIT_PREFIX"):
            env.pop(key, None)
        env.update(GIT_TERMINAL_PROMPT="0", GIT_LITERAL_PATHSPECS="1",
                   GIT_OPTIONAL_LOCKS="0", GIT_NO_LAZY_FETCH="1", LC_ALL="C")
        command = ["git", "--no-pager", "-c", "color.ui=false",
                   "-c", "core.fsmonitor=false", *args]
        try:
            proc = subprocess.run(command, input=data or b"", capture_output=True,
                                  cwd=self.root, env=env, timeout=120)
        except FileNotFoundError as error:
            raise GitError("Git or the repository folder is missing. Check Git and PATH.") from error
        except subprocess.TimeoutExpired as error:
            raise GitError("Git timed out. Refresh to check repository state.") from error
        if proc.returncode and proc.returncode not in allow:
            raise GitError(decode(proc.stderr or proc.stdout).strip()[:2400]
                           or f"Git exited with code {proc.returncode}.")
        return proc

    def git(self, *args, **kwargs):
        return self.run(*args, **kwargs).stdout

    def head(self):
        return decode(self.git("rev-parse", "--verify", "-q", "HEAD", allow=(1,))).strip()

    def branch(self):
        raw = self.git("symbolic-ref", "--quiet", "--short", "HEAD", allow=(1,))
        return display(without_lf(raw))

    def refs(self):
        fmt = "%(refname)%00%(objectname)%00%(*objectname)%00%(subject)"
        rows = self.git("for-each-ref", "--sort=-committerdate", "--format=" + fmt,
                        "refs/heads", "refs/remotes", "refs/tags")
        result = []
        for row in rows.split(b"\n"):
            if not row:
                continue
            ref, oid, target, subject = row.split(b"\0", 3)
            _, kind, name = ref.split(b"/", 2)
            result.append(dict(kind=decode(kind), name=display(name),
                               oid=decode(target or oid), title=display(subject)))
        return result

    def history(self, head, refs, limit=4000):
        """Load a topological window. Include detached and out-of-window HEAD."""
        fmt = "%H%x00%P%x00%an%x00%aI%x00%s"
        def read(*args):
            raw = self.git("log", "--no-show-signature", "--date-order", "-z",
                           "--format=" + fmt, *args, "--")
            fields = raw.split(b"\x00")
            return [Commit(decode(o), decode(p).split(), display(a), decode(d), display(t))
                    for o, p, a, d, t in zip(*[iter(fields)] * 5)]

        items = read(f"--max-count={limit + 1}", "--all", *(["HEAD"] if head else []))
        more = len(items) > limit
        items = items[:limit]
        by_id = {c.oid: c for c in items}
        if head and head not in by_id:
            pinned = read("-1", "HEAD")[0]
            items.append(pinned)
            by_id[head] = pinned
        for ref in refs:
            if ref["oid"] in by_id:
                prefix = "tag: " if ref["kind"] == "tags" else ""
                by_id[ref["oid"]].refs.append(prefix + ref["name"])
        return items[::-1], more

    def staged_state(self):
        return self.git("diff", "--cached", "--no-renames", "--no-ext-diff",
                        "--no-textconv", "--raw", "--no-abbrev", "-z", "--")

    def changes(self):
        rows = self.git("status", "--porcelain=v1", "-z", "--untracked-files=all",
                        "--no-renames").split(b"\0")
        result = []
        for row in rows:
            if not row:
                continue
            xy, path = decode(row[:2]), row[3:]
            if xy == "??":
                result.append(File(path, "?", "unstaged"))
            elif xy in {"DD", "AU", "UD", "UA", "DU", "AA", "UU"}:
                result.append(File(path, "U", "unstaged"))
            else:
                for code, area in zip(xy, ("staged", "unstaged")):
                    if code != " ":
                        result.append(File(path, code, area))
        for area in ("unstaged", "staged"):
            data = self.git("diff", "--numstat", "-z", "--no-renames", "--no-ext-diff",
                            "--no-textconv", *(["--cached"] if area == "staged" else []), "--")
            self.apply_stats([f for f in result if f.area == area], data)
        return sorted(result, key=lambda item: item.area, reverse=True)

    @staticmethod
    def apply_stats(files, raw):
        by_path = {entry.path: entry for entry in files}
        for record in raw.split(b"\0"):
            if not record:
                continue
            a, d, path = record.split(b"\t", 2)
            if path in by_path:
                entry = by_path[path]
                entry.binary = a == b"-"
                if not entry.binary:
                    entry.added, entry.removed = int(a), int(d)

    @staticmethod
    def revisions(commit):
        if commit.parents:
            return [commit.parents[0], commit.oid]
        return ["--root", commit.oid]

    def details(self, commit):
        args = ["diff-tree", "-r", "--no-commit-id", "--no-renames", "-z",
                "--no-ext-diff", "--no-textconv", *self.revisions(commit), "--"]
        raw = self.git(*args[:1], "--name-status", *args[1:]).split(b"\0")
        files = [File(path, decode(code), "history") for code, path in zip(*[iter(raw)] * 2)]
        self.apply_stats(files, self.git(*args[:1], "--numstat", *args[1:]))
        body = self.git("show", "--no-show-signature", "-s", "--format=%b", commit.oid, "--")
        return files, decode(body).strip()

    def patch(self, entry, commit=None):
        common = ["--no-color", "--no-ext-diff", "--no-textconv", "--no-renames",
                  "--diff-algorithm=histogram", "--unified=4"]
        if entry.area == "history":
            args = ["diff-tree", "-p", "--no-commit-id", *common, *self.revisions(commit)]
        elif entry.code == "?":
            path = self.root / os.fsdecode(entry.path)
            if not path.is_symlink() and not path.is_file():
                raise GitError("Only regular files and symbolic links can be previewed.")
            if path.lstat().st_size > 8_000_000:
                raise GitError("This untracked file is too large to preview.")
            args = ["diff", "--no-index", *common, "--", "/dev/null", entry.path]
            return self.git(*args, allow=(1,))
        else:
            args = ["diff", *common]
            if entry.area == "staged":
                args.append("--cached")
        return self.git(*args, "--", entry.path)

    def stage(self, entry):
        if entry.area == "unstaged":
            self.git("add", "--", entry.path)
        elif entry.area == "staged":
            if self.head():
                self.git("restore", "--staged", "--", entry.path)
            else:
                self.git("rm", "--cached", "--", entry.path)
        else:
            raise GitError("Select a working tree file.")

    def commit(self, message):
        if not message.strip():
            raise GitError("Enter a commit message.")
        self.git("commit", "--file=-", data=message.strip().encode("utf-8"))

    def create(self, name):
        if not name or name.startswith("-") or name.startswith("@{"):
            raise GitError("Enter a valid branch name.")
        self.git("check-ref-format", "--branch", name)
        self.git("branch", "--", name, "HEAD")

    def switch(self, name):
        if name.startswith("-") or name.startswith("@{"):
            raise GitError("Invalid branch name.")
        self.git("switch", "--no-guess", "--no-overwrite-ignore", "--", name)
