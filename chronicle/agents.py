"""Local CLI adapters. Discovery never invokes the candidate or reads its config."""

import os
import shutil
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class Adapter:
    name: str
    command: str

    def arguments(self, writable):
        raise ValueError("Launch unavailable for this adapter.")

    def consume(self, run, event):
        """Implement only for a documented event stream."""

    def discover(self, settings):
        enabled = settings.get("enabled", True) and settings.get(self.command + "Enabled", True)
        custom = settings.get(self.command + "Path", "").strip()
        candidate = ""
        if enabled:
            candidate = custom or shutil.which(self.command) or ""
            # Never search a repository-relative PATH entry or fall back from a broken override.
            if not (os.path.isabs(candidate) and Path(candidate).is_file()
                    and os.access(candidate, os.X_OK)):
                candidate = ""
        return dict(name=self.name, key=self.command, path=candidate, enabled=enabled,
                    launch=type(self).arguments is not Adapter.arguments)


class Codex(Adapter):
    def arguments(self, writable):
        return ["exec", "--json", "--ephemeral", "--sandbox",
                "workspace-write" if writable else "read-only", "-"]

    def consume(self, run, event):
        kind = event.get("type")
        if kind == "thread.started":
            run.log("Thread started")
        elif kind == "turn.started":
            run.result = "Unknown"
            run.log("Turn started")
        elif kind in ("turn.completed", "turn.failed"):
            run.result = "Completed" if kind == "turn.completed" else "Failed"
            run.log(kind.replace(".", " ").capitalize())
        elif kind == "error":
            run.log("CLI reported an error")
        elif kind in ("item.started", "item.completed"):
            item = event.get("item")
            if not isinstance(item, dict):
                return
            name = item.get("type")
            if name not in ("command_execution", "file_change", "agent_message",
                            "mcp_tool_call", "web_search", "todo_list"):
                return
            run.log(name.replace("_", " ").capitalize() + " · " + kind[5:])
            if kind == "item.completed" and name == "agent_message":
                run.answer(item.get("text"))
            if (kind == "item.completed" and name == "file_change"
                    and item.get("status") == "completed"):
                for change in item.get("changes") or []:
                    if isinstance(change, dict):
                        run.changed(change.get("path"))


class Claude(Adapter):
    def arguments(self, writable):
        if writable:
            raise ValueError("Workspace mode is only available for Codex.")
        return ["-p", "--output-format", "json", "--permission-mode", "plan"]

    def consume(self, run, event):
        if event.get("type") == "result" and isinstance(event.get("is_error"), bool):
            run.result = "Failed" if event["is_error"] else "Completed"
            if run.result == "Completed":
                run.answer(event.get("result"))
            run.log("Result received")


ADAPTERS = {a.command: a for a in (
    Codex("Codex", "codex"), Claude("Claude Code", "claude"), Adapter("OpenCode", "opencode")
)}


def discover(settings):
    return [agent.discover(settings) for agent in ADAPTERS.values()]
