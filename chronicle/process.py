"""Run noninteractive Git commands without a shell or repository hooks."""

import os
import re
import signal
import subprocess
import time
from contextvars import ContextVar

git_executable = ContextVar("git_executable", default="git")


def select_git(path):
    if path and not (os.path.isabs(path) and os.path.isfile(path) and os.access(path, os.X_OK)):
        raise GitError("Choose an absolute path to an executable Git binary.")
    git_executable.set(path or "git")



class GitError(Exception):
    pass


def decode(data: bytes) -> str:
    return data.decode("utf-8", "replace")


def public_error(message):
    message = re.sub(r"(?i)(https?://|ssh://)[^\s/]*@", r"\1[redacted]@", message)
    return re.sub(r"(?i)(https?://[^\s?]+)\?\S+", r"\1?[redacted]", message)[:2400]


def run_git(root, *args, allow=(), data=None, cancel=None, output=None):
    env = os.environ.copy()
    for key in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR",
                "GIT_OBJECT_DIRECTORY", "GIT_NAMESPACE", "GIT_PREFIX", "GIT_EXTERNAL_DIFF"):
        env.pop(key, None)
    env.update(GIT_TERMINAL_PROMPT="0", GIT_LITERAL_PATHSPECS="1",
               GIT_OPTIONAL_LOCKS="0", GIT_NO_LAZY_FETCH="1", LC_ALL="C",
               GIT_ALLOW_PROTOCOL="https:ssh:file", GIT_EDITOR="false")
    if args[0] == "stash":
        # Stash passes internal magic pathspecs to its child commands.
        env.pop("GIT_LITERAL_PATHSPECS", None)
    settings = ("color.ui=false", "core.fsmonitor=false", "core.hooksPath=/dev/null",
                "submodule.recurse=false", "fetch.recurseSubmodules=false",
                "push.recurseSubmodules=no", "maintenance.auto=false", "gc.auto=0",
                "merge.autoStash=false", "log.showSignature=false", "push.followTags=false")
    command = [git_executable.get(), "--no-pager"]
    for setting in settings:
        command.extend(["-c", setting])
    command.extend(args)
    try:
        child = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=output or subprocess.PIPE,
                                 stderr=subprocess.PIPE, cwd=root, env=env, start_new_session=True)
    except FileNotFoundError as error:
        raise GitError("Git or the repository folder is missing. Check Git and PATH.") from error
    deadline = time.monotonic() + (600 if args[0] in ("fetch", "push", "clone") else 120)
    with child:
        while True:
            try:
                stdout, stderr = child.communicate(data, timeout=0.15 if cancel else 120)
                break
            except subprocess.TimeoutExpired:
                data = None
                stopped = cancel and cancel.is_set()
                if not stopped and time.monotonic() < deadline:
                    continue
                for sig in (signal.SIGTERM, signal.SIGKILL):
                    try:
                        os.killpg(child.pid, sig)
                    except ProcessLookupError:
                        break
                    try:
                        child.communicate(timeout=1)
                        break
                    except subprocess.TimeoutExpired:
                        pass
                raise GitError(("Cancelled." if stopped else "Git timed out.")
                               + " Refresh to verify repository state.")
    if child.returncode and child.returncode not in allow:
        raise GitError(public_error(decode(stderr or stdout or b"").strip())
                       or f"Git exited with code {child.returncode}.")
    return subprocess.CompletedProcess(command, child.returncode, stdout, stderr)


def check_config(repo):
    # Only inspect key names. Reject local executable settings before status,
    # checkout or transport. System and user credential/SSH settings stay intact.
    fields = repo.git("config", "--show-scope", "--includes", "--name-only",
                      "--list", "-z").split(b"\0")
    blocked = re.compile(rb"^(?:filter\.|merge\..*\.driver$|diff\..*\.(?:command|textconv)$|"
                         rb"tar\..*\.command$|credential\.|core\.(?:sshcommand|askpass|gitproxy|alternateRefsCommand)$|"
                         rb"remote\..*\.(?:uploadpack|receivepack|vcs|mirror|proxy)$|gpg\.|"
                         rb"url\.|branch\..*\.mergeoptions$|http\..*extraheader$)", re.I)
    for scope, key in zip(*[iter(fields)] * 2):
        if scope in (b"local", b"worktree") and blocked.match(key):
            raise GitError("Repository-specific execution or transport settings are unsupported. "
                           "Review local Git configuration in a trusted environment.")
