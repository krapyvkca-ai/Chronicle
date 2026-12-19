"""Validated repository actions. No implicit remote contact during inspection."""

import re
from pathlib import Path
from urllib.parse import urlsplit

from .git import Repository, display
from .process import GitError, decode, run_git

ACTIONS = {"fetch", "pull", "push", "addRemote", "rename", "delete", "tag",
           "merge", "stash", "apply", "pop", "finish", "abort"}


def validate_url(url):
    if not url or url.startswith("-") or any(ord(c) < 32 for c in url):
        raise GitError("Invalid remote address.")
    if Path(url).is_absolute():
        return
    if re.fullmatch(r"(?:[\w.-]+@)?[\w.-]+:(?![:/])[^?#]+", url):
        return
    parsed = urlsplit(url)
    if (parsed.scheme not in ("https", "ssh") or not parsed.hostname or
            parsed.password is not None or (parsed.scheme == "https" and parsed.username)
            or parsed.query or parsed.fragment or "\\" in url):
        raise GitError("Use HTTPS without credentials, SSH or an absolute local path.")


def clone(options):
    url = options["url"]
    validate_url(url)
    folder = Path(options["path"]).expanduser().resolve(strict=True)
    if not folder.is_dir() or any(folder.iterdir()):
        raise GitError("Choose an existing, empty destination folder.")
    run_git(folder, "clone", "--no-local", "--no-recurse-submodules", "--", url, ".")
    return Repository(folder)


def operation(repo):
    for marker, title in (("rebase-merge", "Rebase"), ("rebase-apply", "Rebase / am"),
                          ("CHERRY_PICK_HEAD", "Cherry-pick"), ("REVERT_HEAD", "Revert"),
                          ("MERGE_HEAD", "Merge"), ("BISECT_START", "Bisect"),
                          ("sequencer", "Sequencer")):
        if (repo.git_dir / marker).exists():
            return title
    return ""


def tracking(repo, branch, refs):
    upstream = next((r["upstream"] for r in refs
                     if r["kind"] == "heads" and r["name"] == branch), "")
    ahead = behind = 0
    if upstream:
        result = repo.run("rev-list", "--left-right", "--count", "HEAD...@{upstream}",
                          "--", allow=(128,))
        if result.returncode:
            upstream = ""
        else:
            ahead, behind = map(int, result.stdout.split())
    return dict(upstream=upstream, ahead=ahead, behind=behind)


def stashes(repo):
    raw = repo.git("stash", "list", "--format=%H%x00%gs", "-z")
    return [dict(oid=decode(oid), title=display(title))
            for oid, title in zip(*[iter(raw.split(b"\0"))]*2)]


def remotes(repo):
    result = {}
    for name in decode(repo.git("remote")).splitlines():
        urls = []
        for mode in ([], ["--push"]):
            lines = decode(repo.git("remote", "get-url", "--all", *mode, "--", name)).splitlines()
            urls.append(lines)
        result[name] = urls
    return result


def valid_ref(repo, name, kind="heads"):
    if not name or name.startswith(("-", "@{")) or name == "HEAD":
        raise GitError("Invalid reference name.")
    repo.git("check-ref-format", "refs/" + kind + "/" + name)


def endpoints(urls):
    """Display transport destinations only after rejecting embedded credentials."""
    def describe(values):
        if len(values) != 1:
            return "Multiple destinations (unsupported)"
        try:
            validate_url(values[0])
        except (GitError, ValueError):
            return "Unsupported address"
        return values[0]
    return {name: dict(fetch=describe(pair[0]), push=describe(pair[1]))
            for name, pair in urls.items()}


def sync(session, action, remote):
    repo = session.repo
    current = remotes(repo)
    if remote not in current or current != session.urls or remote.startswith("-"):
        raise GitError("Select a configured remote after refreshing.")
    urls = current[remote][int(action == "push")]
    if len(urls) != 1:
        raise GitError("Choose a remote with a single destination.")
    validate_url(urls[0])
    if action != "push":
        # Do not let a custom fetch refspec rewrite arbitrary local references.
        mappings = decode(repo.git("config", "--get-all", f"remote.{remote}.fetch",
                                  allow=(1,))).splitlines()
        prefix = f"refs/remotes/{remote}/"
        for rule in mappings:
            src, _, dst = rule.lstrip("+").partition(":")
            if not src.startswith("refs/heads/") or not dst.startswith(prefix):
                raise GitError("Unsupported custom fetch mapping. Review this remote in Git.")
    if action == "fetch":
        repo.git("fetch", "--no-prune", "--no-recurse-submodules", "--", remote,
                 cancel=session.cancel)
        return
    if not session.branch or not session.head:
        raise GitError("Check out a local branch with a commit first.")
    branch = "refs/heads/" + session.branch
    if action == "push":
        repo.git("push", "--porcelain", "--set-upstream", "--", remote, branch + ":" + branch)
    else:
        configured = decode(repo.git("config", "--get", "branch." + session.branch + ".remote",
                                     allow=(1,))).strip()
        if configured != remote or not tracking(repo, session.branch, session.refs)["upstream"]:
            raise GitError("Select the configured upstream remote. Push first to set an upstream.")
        repo.git("fetch", "--no-prune", "--no-recurse-submodules", "--", remote)
        repo.git("merge", "--ff-only", "--no-overwrite-ignore", "--no-edit", "@{upstream}")


def perform(session, op, value):
    repo = session.repo
    state = operation(repo)
    if op in ("finish", "abort"):
        if state != "Merge":
            raise GitError("There is no active merge.")
        if op == "abort":
            repo.git("merge", "--abort")
        else:
            if repo.git("ls-files", "-u", "-z"):
                raise GitError("Resolve and stage all conflicts first.")
            repo.git("commit", "--no-edit")
        return
    if op in ("pull", "merge", "apply", "pop") and repo.changes():
        raise GitError("Commit or stash all changes before continuing.")
    if op in ("fetch", "pull", "push"):
        sync(session, op, value)
    elif op == "addRemote":
        validate_url(value["url"])
        if not re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9._-]*", value["name"]):
            raise GitError("Use a short remote name such as origin.")
        repo.git("remote", "add", "--", value["name"], value["url"])
    elif op == "tag":
        valid_ref(repo, value, "tags")
        repo.git("tag", "--", value, "HEAD")
    elif op in ("rename", "delete", "merge"):
        name = value["old"] if op == "rename" else value
        valid_ref(repo, name)
        ref = "refs/heads/" + name
        expected = next((r["oid"] for r in session.refs
                         if r["name"] == name and r["kind"] == "heads"), "")
        if not expected or decode(repo.git("rev-parse", "--verify", ref)).strip() != expected:
            raise GitError("Branch changed. Refresh first.")
        if op == "rename":
            valid_ref(repo, value["name"])
            repo.git("branch", "-m", "--", name, value["name"])
        elif op == "delete":
            if repo.run("merge-base", "--is-ancestor", expected, "HEAD", allow=(1,)).returncode:
                raise GitError("This branch is not fully merged into HEAD.")
            repo.git("branch", "-d", "--", name)
        else:
            if not session.branch:
                raise GitError("Switch to a branch before merging.")
            repo.git("merge", "--no-edit", "--no-overwrite-ignore", "--", ref)
    elif op == "stash":
        if not repo.changes():
            raise GitError("Nothing to stash.")
        repo.git("stash", "push", "--include-untracked", "-m", value or "Chronicle")
    elif op in ("apply", "pop"):
        if stashes(repo) != session.stash_list or not 0 <= value < len(session.stash_list):
            raise GitError("Stash list changed. Refresh first.")
        repo.git("stash", op, f"stash@{{{value}}}")
    else:
        raise GitError("Unsupported operation.")


def survey(paths, cancel):
    """Inspect only worktrees explicitly saved in the workspace."""
    projects = {}
    for path in paths:
        if cancel.is_set():
            raise GitError("Workspace refresh cancelled.")
        try:
            repo = Repository(path)
            if str(repo.root) != path:
                raise GitError("The saved worktree no longer exists.")
            branch = repo.branch()
            status = repo.git("status", "--porcelain=v1", "-z", "--find-renames",
                              "--untracked-files=all", cancel=cancel)
            paths = iter(status.split(b"\0"))
            dirty = 0
            for record in paths:
                if record:
                    dirty += 1
                    if b"R" in record[:2] or b"C" in record[:2]:
                        next(paths)
            date = decode(repo.git("log", "-1", "--format=%aI", "HEAD", "--",
                                   allow=(128,))).strip()
            projects[path] = dict(branch=branch, dirty=dirty, date=date,
                                  operation=operation(repo), **tracking(repo, branch, repo.refs()))
        except (GitError, OSError, ValueError):
            if cancel.is_set():
                raise GitError("Workspace refresh cancelled.")
            projects[path] = dict(unavailable=True)
    return projects
