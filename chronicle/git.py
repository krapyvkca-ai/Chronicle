"""Local Git plumbing. Never run on the GUI thread."""

import os
import tempfile
from .process import GitError, decode, run_git, check_config
from pathlib import Path

from .authors import TRAILERS, coauthors, contact
from .models import Commit, File, display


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

        check_config(self)
        self.git_dir = Path(os.fsdecode(without_lf(self.git("rev-parse", "--absolute-git-dir"))))

    def run(self, *args, **kwargs):
        return run_git(self.root, *args, **kwargs)

    def git(self, *args, **kwargs):
        return self.run(*args, **kwargs).stdout

    def head(self):
        return decode(self.git("rev-parse", "--verify", "-q", "HEAD", allow=(1,))).strip()

    def branch(self):
        raw = self.git("symbolic-ref", "--quiet", "HEAD", allow=(1,))
        return display(without_lf(raw).removeprefix(b"refs/heads/"))

    def refs(self):
        fmt = "%(refname)%00%(objectname)%00%(*objectname)%00%(upstream:short)%00%(subject)"
        rows = self.git("for-each-ref", "--sort=-committerdate", "--format=" + fmt,
                        "refs/heads", "refs/remotes", "refs/tags")
        result = []
        for row in rows.split(b"\n"):
            if not row:
                continue
            ref, oid, target, upstream, subject = row.split(b"\0", 4)
            _, kind, name = ref.split(b"/", 2)
            result.append(dict(kind=decode(kind), name=display(name), upstream=display(upstream),
                               oid=decode(target or oid), title=display(subject)))
        return result

    def history(self, head, refs, limit=4000, branch="", offset=0, cancel=None):
        """Load a topological window. Include detached and out-of-window HEAD."""
        fmt = "%H%x00%P%x00%aN%x00%aE%x00%aI%x00%s%x00" + TRAILERS
        def read(*args):
            raw = self.git("log", "--no-show-signature", "--date-order", "-z",
                           "--format=" + fmt, *args, "--", cancel=cancel)
            fields = raw.split(b"\x00")
            records = list(zip(*[iter(fields)] * 7))
            groups = coauthors(self, [row[6] for row in records])
            return [Commit(decode(o), decode(p).split(), display(a), decode(d), display(t),
                           coauthors=[person for person, _, _ in group],
                           contacts=(contact(display(a), email), *(contact(n, e) for n, e, _ in group)),
                           codex=any(flag for _, _, flag in group))
                    for (o, p, a, email, d, t, _), group in zip(records, groups)]

        tips = [branch] if branch else ["--branches", "--tags", "--remotes"] + (["HEAD"] if head else [])
        items = read(f"--max-count={limit + 1}", f"--skip={offset}", *tips)
        more = len(items) > limit
        items = items[:limit]
        by_id = {c.oid: c for c in items}
        if head and head not in by_id and not branch and not offset:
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
                        "--find-renames").split(b"\0")
        result = []
        records = iter(rows)
        for row in records:
            if not row:
                continue
            xy, path = decode(row[:2]), row[3:]
            source = next(records) if "R" in xy or "C" in xy else b""
            if xy == "??":
                result.append(File(path, "?", "unstaged"))
            elif xy in {"DD", "AU", "UD", "UA", "DU", "AA", "UU"}:
                result.append(File(path, "U", "unstaged"))
            else:
                for code, area in zip(xy, ("staged", "unstaged")):
                    if code != " ":
                        result.append(File(path, code, area, source=source if code in "RC" else b""))
        for area in ("unstaged", "staged"):
            data = self.git("diff", "--numstat", "-z", "--find-renames", "--no-ext-diff",
                            "--no-textconv", *(["--cached"] if area == "staged" else []), "--")
            self.apply_stats([f for f in result if f.area == area], data)
        return sorted(result, key=lambda f: (f.area == "staged", f.code == "?"))

    @staticmethod
    def apply_stats(files, raw):
        by_path = {entry.path: entry for entry in files}
        records = iter(raw.split(b"\0"))
        for record in records:
            if not record:
                continue
            a, d, path = record.split(b"\t", 2)
            if not path:
                next(records)
                path = next(records)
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
        args = ["diff-tree", "-r", "--no-commit-id", "--find-renames", "-z",
                "--no-ext-diff", "--no-textconv", *self.revisions(commit), "--"]
        raw = self.git(*args[:1], "--name-status", *args[1:]).split(b"\0")
        files = []
        records = iter(raw)
        for code in records:
            if code:
                source = next(records) if code[:1] in (b"R", b"C") else b""
                files.append(File(next(records), decode(code[:1]), "history", source=source))
        self.apply_stats(files, self.git(*args[:1], "--numstat", *args[1:]))
        body = self.git("show", "--no-show-signature", "-s", "--format=%b", commit.oid, "--")
        return files, decode(body).strip()

    def preview_output(self, *args, allow=()):
        # Git can emit a patch much larger than the preview. Keep the surplus
        # out of the Python heap and return one extra byte to signal truncation.
        with tempfile.TemporaryFile() as output:
            self.run(*args, allow=allow, output=output)
            output.seek(0)
            return output.read(2_000_001)

    def patch(self, entry, commit=None):
        common = ["--no-color", "--no-ext-diff", "--no-textconv", "--find-renames",
                  "--src-prefix=a/", "--dst-prefix=b/",
                  "--diff-algorithm=histogram", "--unified=4"]
        if entry.area == "history":
            args = ["diff-tree", "-p", "--no-commit-id", *common, *self.revisions(commit)]
        elif entry.code == "?":
            path = self.root / os.fsdecode(entry.path)
            if not path.is_symlink() and not path.is_file():
                raise GitError("Only regular files and symbolic links can be previewed.")
            if path.lstat().st_size > 8_000_000:
                raise GitError("This untracked file is too large to preview.")
            args = ["diff", "--no-index", *common, "--", "/dev/null", b"./" + entry.path]
            return self.preview_output(*args, allow=(1,))
        else:
            args = ["diff", *common]
            if entry.area == "staged":
                args.append("--cached")
        return self.preview_output(*args, "--", *([entry.source] if entry.source else []), entry.path)

    def stage(self, entry):
        if entry.area == "unstaged":
            self.git("add", "--", entry.path)
        elif entry.area == "staged":
            if self.head():
                self.git("restore", "--staged", "--", *([entry.source] if entry.source and entry.code == "R" else []), entry.path)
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
