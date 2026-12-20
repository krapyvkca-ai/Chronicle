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


ADAPTERS = {a.command: a for a in (
    Adapter("Codex", "codex"), Adapter("Claude Code", "claude"), Adapter("OpenCode", "opencode")
)}


def discover(settings):
    return [agent.discover(settings) for agent in ADAPTERS.values()]
