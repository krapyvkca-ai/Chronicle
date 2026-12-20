"""Independent agent control queue and bounded, in-memory process supervision."""

import json
import os
import signal
import subprocess
import time
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from threading import RLock, Thread

from .process import select_git
from .agents import ADAPTERS, discover
from .git import Repository, GitError


def now():
    return int(time.time() * 1000)


class Run:
    def __init__(self, adapter, root, title, process):
        self.adapter = adapter
        self.root = root
        self.process = process
        self.lock = RLock()
        self.result = "Unknown"
        self.stopped = False
        self.view = dict(id=uuid.uuid4().hex, key=adapter.command, name=adapter.name,
                         path=str(root), repo=root.name, title=title, start=now(), end=0,
                         status="Working", events=[], files=[], answer="")
        self.log("Process started")

    def log(self, text):
        events = self.view["events"]
        events.append(dict(time=now(), text=text))
        del events[:-80]

    def changed(self, path):
        if not isinstance(path, str) or not path:
            return
        absolute = Path(os.path.normpath(self.root / path))
        files = self.view["files"]
        if absolute.is_relative_to(self.root) and len(files) < 100:
            name = str(absolute.relative_to(self.root))
            if len(name) <= 512 and name not in files:
                files.append(name)

    def answer(self, text):
        if isinstance(text, str):
            self.view["answer"] = text[:16384]

    def read(self, prompt):
        proc = self.process
        try:
            with proc.stdin:
                proc.stdin.write(prompt)
            with proc.stdout:
                while line := proc.stdout.readline(1048577):
                    if len(line) > 1048576:
                        while line and not line.endswith(b"\n"):
                            line = proc.stdout.readline(65536)
                        continue
                    try:
                        data = json.loads(line)
                        if isinstance(data, dict):
                            with self.lock:
                                self.adapter.consume(self, data)
                    except (ValueError, UnicodeError, RecursionError, TypeError):
                        continue
        except OSError:
            self.kill(signal.SIGTERM)
        finally:
            proc.stdout.close()
            code = proc.wait()
            with self.lock:
                status = "Failed" if code or self.stopped else self.result
                self.view.update(end=now(), status=status)
                self.log("Stopped by user" if self.stopped else f"Process exited ({code})")

    def kill(self, sig):
        try:
            os.killpg(self.process.pid, sig)
        except ProcessLookupError:
            pass

    def stop(self):
        if not self.view["end"]:
            self.stopped = True
            self.kill(signal.SIGTERM)
            self.thread.join(0.6)
            if self.thread.is_alive():
                self.kill(signal.SIGKILL)
                self.thread.join(1)


class Hub:
    def __init__(self):
        self.queue = ThreadPoolExecutor(max_workers=1, thread_name_prefix="agent-control")
        self.runs = []
        self.settings = {}

    def launch(self, value):
        adapter = ADAPTERS[value["key"]]
        path = adapter.discover(self.settings)["path"]
        if not path or value.get("confirmed") is not True or path != value.get("binary"):
            raise ValueError("Check the executable and confirm this launch again.")
        title = value["title"].strip()
        prompt = value["prompt"].strip().encode()
        if not title or not prompt or len(title) > 100 or len(prompt) > 4096:
            raise ValueError("Enter a task name and a prompt up to 4096 bytes.")
        select_git(self.settings.get("gitPath", ""))
        root = Repository(value["path"]).root
        if str(root) != value["path"]:
            raise ValueError("The repository path changed. Open it again.")
        if sum(not r.view["end"] for r in self.runs) >= 4:
            raise ValueError("Four sessions are already running.")
        args = adapter.arguments(value.get("write") is True)
        process = subprocess.Popen([path, *args], cwd=root, stdin=subprocess.PIPE,
                                   stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                   start_new_session=True)
        run = Run(adapter, root, title, process)
        run.thread = Thread(target=run.read, args=(prompt,), daemon=True)
        run.thread.start()
        self.runs.insert(0, run)
        return run.view["id"]

    def handle(self, request):
        op = request["hub"]
        value = request.get("value")
        reply = {"hub": op}
        try:
            if op == "discover":
                self.settings = value
                reply["agents"] = discover(value)
                reply["desktop"] = bool(os.getenv("DBUS_SESSION_BUS_ADDRESS") and
                                        os.access("/usr/bin/notify-send", os.X_OK))
                enabled = {a["key"] for a in reply["agents"] if a["enabled"]}
                for run in self.runs:
                    if run.adapter.command not in enabled:
                        run.stop()
                self.runs = [r for r in self.runs if r.adapter.command in enabled]
            elif op == "notify":
                if value in ("Agent task finished", "Git operation finished", "Operation failed"):
                    try:
                        subprocess.run(["/usr/bin/notify-send", "Chronicle", value],
                                       capture_output=True, timeout=3, check=True)
                    except (OSError, subprocess.SubprocessError):
                        reply["desktop"] = False
                return reply
            elif op == "launch":
                reply["startedId"] = self.launch(value)
            elif op == "stop":
                for run in self.runs:
                    if run.view["id"] == value:
                        run.stop()
            elif op == "clear":
                self.runs = [r for r in self.runs if not r.view["end"]]
        except (KeyError, OSError, GitError):
            reply["error"] = "Cannot start the agent. Verify the repository and executable."
        except ValueError as exc:
            reply["error"] = str(exc)
        active = [r for r in self.runs if not r.view["end"]]
        self.runs = active + [r for r in self.runs if r not in active][:20]
        views = []
        for run in self.runs:
            with run.lock:
                views.append(dict(run.view, events=run.view["events"][:], files=run.view["files"][:]))
        reply["sessions"] = views
        return reply

    def close(self):
        self.queue.shutdown(cancel_futures=True)
        for run in self.runs:
            run.stop()
