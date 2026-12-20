"""Single-owner session, shared by both Qt hosts."""

from copy import copy
from dataclasses import replace
from pathlib import Path
from time import perf_counter
from threading import Event

from . import operations, merge, authors
from .process import check_config, public_error, select_git, git_executable, run_git, decode

from .diff import rows, editable, selected_patch
from .git import GitError, Repository
from .graph import layout
from .snapshot import Snapshot


class Session:
    def __init__(self):
        self.cancel = Event()
        self.repo = None
        self.chunk = self.limit = 4000
        self.cache_enabled = True
        self.offset = 0
        self.filter_ref = ""
        self.author = ""
        self.contact = self.role = ""
        self.comparison = ""
        self.diff_commit = None
        self.snapshot = None
        self.selected = ""
        self.files = []
        self.changes = []
        self.head = ""
        self.cached = None
        self.previewed = None
        self.conflict = None

    def handle(self, request):
        # Never publish a half-refreshed file list after an error. Git itself may
        # have advanced, so the next write still checks HEAD and the index.
        pending = copy(self)
        if self.snapshot:
            pending.snapshot = copy(self.snapshot)
            pending.snapshot.stack = self.snapshot.stack.copy()
        started = perf_counter()
        response = pending._dispatch(request)
        response["elapsed"] = round((perf_counter() - started) * 1000, 1)
        if "error" not in response:
            self.__dict__.update(pending.__dict__)
        return response

    def _dispatch(self, request):
        op = request["op"]
        value = request.get("value")
        try:
            options = request.get("options", {})
            select_git(options.get("gitPath", ""))
            self.cache_enabled = options.get("cache", True)
            if not self.cache_enabled or op == "clearCache":
                self.cached = None
            if op == "clearCache":
                return dict(op=op)
            if op == "diagnostics":
                cwd = self.repo.root if self.repo else Path.home()
                def read(*args):
                    return decode(run_git(cwd, *args, allow=(1,)).stdout).strip()
                scope = [] if self.repo else ["--global"]
                return dict(op=op, version=read("--version"),
                            name=read("config", *scope, "--get", "user.name"),
                            email=read("config", *scope, "--get", "user.email"))
            if op == "survey":
                return dict(op=op, projects=operations.survey(value, self.cancel))
            if self.repo and op not in ("open", "init", "clone"):
                check_config(self.repo)
            if op in ("open", "init", "clone"):
                fresh = Session()
                fresh.cancel = self.cancel
                fresh.cache_enabled = self.cache_enabled
                size = options.get("history", 4000)
                fresh.chunk = fresh.limit = size if size in (500, 1000, 2000, 4000) else 4000
                fresh.repo = (operations.clone(value) if op == "clone"
                              else Repository(Path(value).expanduser(), op == "init"))
                # Retain only the last immutable, bounded history window.
                if op == "open":
                    fresh.cached = self.cached
                response = fresh.refresh(reuse=True)
                self.__dict__.update(fresh.__dict__)
            elif not self.repo:
                raise GitError("Open a repository first.")
            elif op == "conflict":
                view, self.conflict = merge.inspect(self.repo, self.changes[value])
                response = dict(view=view, index=value)
            elif op == "refresh":
                response = self.refresh()
            elif op == "tree":
                if value not in self.by_id:
                    raise GitError("Choose a commit from the current graph.")
                self.snapshot = Snapshot(self.repo, value)
                response = dict(tree=self.snapshot.folder())
            elif op == "folder":
                response = dict(tree=self.snapshot.folder(value))
            elif op == "blob":
                response = dict(blob=self.snapshot.file(value))
            elif op == "compareFile":
                response = dict(historicalPatch=self.snapshot.compare())
            elif op == "export":
                self.snapshot.export(value["folder"], value["archive"])
                response = {}
            elif op == "contributors":
                response = dict(people=authors.aggregate(self.repo, self.cancel))
            elif op == "compare":
                if value and value not in self.by_id:
                    raise GitError("Select a visible comparison base.")
                self.comparison = value
                response = self.details(self.selected)
            elif op in ("more", "newer", "filter", "atHead"):
                if op == "more":
                    if self.limit < self.chunk * 2:
                        self.limit = self.chunk * 2
                    else:
                        self.offset += self.chunk
                elif op == "newer":
                    self.offset = max(0, self.offset - self.chunk)
                else:
                    self.offset, self.limit = 0, self.chunk
                    self.filter_ref = value["ref"] if op == "filter" else ""
                    self.author = value["author"] if op == "filter" else ""
                    self.contact = value.get("contact", "") if op == "filter" else ""
                    self.role = value.get("role", "") if op == "filter" else ""
                self.comparison = ""
                response = self.refresh(follow=op == "atHead")
            elif op == "findOlder":
                response = self.older(value.strip())
            elif op == "find":
                response = self.find(value)
            elif op == "select":
                response = self.details(value)
            elif op in ("diff", "working"):
                response = self.preview(value, op == "working")
            elif op in operations.ACTIONS or op in ("resolve", "partial", "stage", "commit", "create", "switch"):
                state = operations.operation(self.repo)
                if state and op not in ("stage", "resolve", "finish", "abort", "fetch"):
                    raise GitError(f"{state} in progress. Finish it before running this action.")
                if self.repo.head() != self.head or self.repo.branch() != self.branch:
                    raise GitError("HEAD changed outside Chronicle. Refresh before continuing.")
                if op != "create" and self.repo.staged_state() != self.index_state:
                    raise GitError("The index changed outside Chronicle. Refresh and review staged files.")
                if op in operations.ACTIONS:
                    operations.perform(self, op, value)
                elif op == "resolve":
                    merge.save(self.repo, self.changes[value["index"]], self.conflict, value["text"])
                elif op == "partial":
                    self.partial(value)
                elif op == "stage":
                    self.repo.stage(self.changes[value])
                elif op == "switch":
                    if not any(r["name"] == value and r["kind"] == "heads" for r in self.refs):
                        raise GitError("Choose a local branch.")
                    self.repo.switch(value)
                elif op == "create":
                    self.repo.create(value)
                else:
                    self.repo.commit(value)
                response = self.refresh(follow=op in ("commit", "switch", "pull", "merge", "finish", "abort"),
                                        reuse=op in ("stage", "partial"))
            else:
                raise GitError("Unknown command.")
            return dict(op=op, **response)
        except (GitError, OSError, ValueError, IndexError, KeyError) as error:
            if op in ("merge", "apply", "pop", "pull", "finish", "abort") and self.repo:
                try:
                    check_config(self.repo)
                    return dict(op=op, warning=public_error(str(error)), **self.refresh())
                except (GitError, OSError, ValueError):
                    pass
            return dict(op=op, error=public_error(str(error)))

    def find(self, value):
        query = value["term"].strip()
        if not self.by_id or not query:
            return dict(miss=True)
        ids = list(self.by_id)
        matches = self.matches(query, self.by_id.values())
        cursor = ids.index(self.selected)
        for step in range(1, len(ids) + 1):
            item = self.by_id[ids[(cursor + value["direction"] * step) % len(ids)]]
            if item.oid in matches:
                return self.details(item.oid)
        return dict(miss=True)

    def matches(self, query, commits):
        if not commits:
            return set()
        ids = "\n".join(c.oid for c in commits) + "\n"
        found = set(self.repo.git(
            "log", "--no-walk=unsorted", "--stdin", "--fixed-strings",
            "--regexp-ignore-case", "--grep=" + query, "--format=%H",
            data=ids.encode(), cancel=self.cancel).decode().split())
        term = query.casefold()
        for c in commits:
            metadata = (c.oid, c.title, c.author, c.date, *c.refs, *c.coauthors)
            if any(term in part.casefold() for part in metadata):
                found.add(c.oid)
        return found

    def older(self, query):
        """Search bounded batches. Only publish a new window after a match."""
        offset = self.offset + self.limit
        while query:
            if self.cancel.is_set():
                raise GitError("Search cancelled.")
            commits, more = self.repo.history(self.head, self.refs, self.limit, self.filter_ref,
                                              offset, cancel=self.cancel)
            batch = self.filtered(commits)
            matches = self.matches(query, batch)
            if matches:
                self.offset = offset
                self.comparison = ""
                self.selected = next(c.oid for c in reversed(batch) if c.oid in matches)
                expected = self.selected
                result = self.refresh()
                if expected != self.selected:
                    raise GitError("History changed. Refresh before searching again.")
                return result
            if not more:
                break
            offset += self.limit
        return dict(miss=True)

    def filtered(self, commits):
        if self.role == "codex":
            return [c for c in commits if c.codex]
        if self.contact:
            def matches(commit):
                start = 1 if self.role == "coauthor" else 0
                end = 1 if self.role == "author" else None
                return self.contact in commit.contacts[start:end]
            return [c for c in commits if matches(c)]
        if self.author:
            return [c for c in commits if self.author == c.author or self.author in c.coauthors]
        return commits

    def history_key(self):
        repo = self.repo
        def stamp(path):
            try:
                info = path.stat()
                return info.st_ino, info.st_size, info.st_mtime_ns
            except FileNotFoundError:
                return None
        return (git_executable.get(), repo.root, repo.git_dir, self.head, self.refs, self.limit, self.offset,
                self.filter_ref, self.author, self.contact, self.role, stamp(repo.root / ".mailmap"),
                stamp(repo.git_dir / "config"), stamp(repo.git_dir / "shallow"))

    def refresh(self, follow=False, reuse=False):
        repo = self.repo
        self.head, self.branch, self.refs = repo.head(), repo.branch(), repo.refs()
        valid = {"refs/" + r["kind"] + "/" + r["name"] for r in self.refs}
        if follow or self.filter_ref not in valid:
            self.filter_ref = ""
        if follow:
            self.author, self.offset = "", 0
            self.contact = self.role = ""
        key = self.history_key()
        if reuse and self.cached and self.cached[0] == key:
            _, commits, graph, more = self.cached
        else:
            commits, more = repo.history(self.head, self.refs, self.limit, self.filter_ref, self.offset)
            commits = self.filtered(commits)
            graph = layout(commits, self.head)
            self.cached = (key, commits, graph, more) if self.cache_enabled else None
        self.by_id = {c.oid: c for c in commits}
        self.previewed = None
        self.conflict = None
        self.index_state = repo.staged_state()
        self.changes = repo.changes()
        if follow or self.selected not in self.by_id:
            self.selected = self.head if self.head in self.by_id else (commits[-1].oid if commits else "")
        if self.comparison not in self.by_id:
            self.comparison = ""
        self.urls = operations.remotes(repo)
        self.stash_list = operations.stashes(repo)
        result = dict(filterRef=self.filter_ref, author=self.author, offset=self.offset,
                      remotes=list(self.urls), endpoints=operations.endpoints(self.urls),
                      stashes=self.stash_list,
                      operation=operations.operation(repo),
                      **operations.tracking(repo, self.branch, self.refs),
                      path=str(repo.root), name=repo.root.name or "/", head=self.head,
                      branch=self.branch, refs=self.refs, graph=graph, more=more,
                      changes=[f.view() for f in self.changes])
        if self.selected:
            result.update(self.details(self.selected))
        else:
            self.files = []
            result.update(selected="", files=[], body="", patch=[], fileIndex=-1)
        return result

    def details(self, oid):
        if oid not in self.by_id:
            raise GitError("Commit outside the loaded history. Load earlier commits first.")
        self.diff_commit = self.by_id[oid]
        if self.comparison and self.comparison != oid:
            self.diff_commit = replace(self.diff_commit, parents=[self.comparison])
        files, body = self.repo.details(self.diff_commit)
        self.selected, self.files = oid, files
        preview = self.preview(0) if files else dict(patch=[], fileIndex=-1)
        return dict(comparison=self.comparison, selected=oid, files=[f.view() for f in files], body=body, **preview)

    def preview(self, index, working=False):
        files = self.changes if working else self.files
        entry = files[index]
        patch = self.repo.patch(entry, self.diff_commit)
        can_edit = working and editable(entry, patch)
        if working:
            self.previewed = (entry, patch) if can_edit else None
        return dict(fileIndex=index, patch=rows(patch), partial=can_edit)

    def partial(self, value):
        if not self.previewed:
            raise GitError("Select a supported text modification first.")
        entry, original = self.previewed
        if entry is not self.changes[value["index"]] or original != self.repo.patch(entry):
            raise GitError("Patch changed. Refresh and review this file.")
        reverse = entry.area == "staged"
        patch = selected_patch(original, value["row"], reverse)
        args = ["apply", "--cached", "--whitespace=nowarn"]
        if reverse:
            args.append("--reverse")
        self.repo.git(*args, "--check", "-", data=patch)
        self.repo.git(*args, "-", data=patch)
