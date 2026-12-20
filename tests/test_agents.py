import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from chronicle.agents import discover


class Discovery(unittest.TestCase):
    def test_missing_disabled_and_override(self):
        with tempfile.TemporaryDirectory() as folder, patch.dict(os.environ, PATH=folder):
            self.assertFalse(any(a["path"] for a in discover({})))
            exe = Path(folder) / "codex"
            exe.write_text("#!/bin/sh\ntouch ran\n")
            exe.chmod(0o700)
            self.assertEqual(discover({})[0]["path"], str(exe))
            for settings in ({"enabled": False}, {"codexEnabled": False},
                             {"codexPath": "codex"}, {"codexPath": "/missing"}):
                self.assertFalse(discover(settings)[0]["path"])
            self.assertEqual(discover({"claudePath": str(exe)})[1]["path"], str(exe))


class Sessions(unittest.TestCase):
    def setUp(self):
        from chronicle.hub import Hub
        from chronicle.git import Repository
        temp = tempfile.TemporaryDirectory(prefix="проект ")
        self.addCleanup(temp.cleanup)
        root = Repository(temp.name, True).root
        self.hub = Hub()
        self.addCleanup(self.hub.close)
        self.exe = root / "test cli"
        self.script("exit 0")
        self.value = dict(key="codex", binary=str(self.exe), title="Review", prompt="--help",
                          confirmed=True, path=str(root))
        self.hub.handle(dict(hub="discover", value=dict(codexPath=str(self.exe))))

    def script(self, body):
        self.exe.write_text("#!/bin/sh\ncat >/dev/null\n" + body + "\n")
        self.exe.chmod(0o700)

    def finish(self):
        self.hub.launch(self.value)
        run = self.hub.runs[0]
        run.thread.join(3)
        self.assertTrue(run.view["end"])
        return run.view

    def test_events(self):
        self.script("""cat <<'END'
not json
{"type":"turn.started"}
{"type":"item.completed","item":{"type":"command_execution","command":"private"}}
{"type":"item.completed","item":{"type":"file_change","status":"completed","changes":[{"path":"a b"},{"path":"../outside"}]}}
{"type":"item.completed","item":{"type":"agent_message","text":"Reviewed"}}
{"type":"turn.completed"}
END""")
        view = self.finish()
        self.assertEqual(view["status"], "Completed")
        self.assertEqual(view["answer"], "Reviewed")
        self.assertEqual(view["files"], ["a b"])
        self.assertNotIn("private", str(view))

    def test_exit_and_consent(self):
        self.assertEqual(self.finish()["status"], "Unknown")
        self.script("exit 3")
        self.assertEqual(self.finish()["status"], "Failed")
        for field in (dict(binary="/bin/true"), dict(confirmed=False)):
            with self.assertRaises(ValueError):
                self.hub.launch(self.value | field)

    def test_parallel_and_disable(self):
        self.script("sleep 30")
        for _ in range(2):
            self.hub.launch(self.value)
        runs = self.hub.runs
        self.assertTrue(all(r.process.poll() is None for r in runs))
        self.hub.handle(dict(hub="discover", value=dict(enabled=False)))
        self.assertTrue(all(r.process.poll() is not None for r in runs))
        self.assertFalse(self.hub.runs)

    def test_cli_failure_and_unavailable_desktop(self):
        import subprocess
        self.script("""echo '{"type":"turn.failed"}'""")
        self.assertEqual(self.finish()["status"], "Failed")
        with patch("chronicle.hub.subprocess.run", side_effect=subprocess.TimeoutExpired("notify",3)):
            result = self.hub.handle(dict(hub="notify", value="Operation failed"))
            self.assertFalse(result["desktop"])
            self.assertNotIn("error",result)

    def test_claude_json(self):
        self.script("""echo '{"type":"result","is_error":false,"result":"OK"}'""")
        self.hub.handle(dict(hub="discover", value=dict(claudePath=str(self.exe))))
        self.value["key"] = "claude"
        view = self.finish()
        self.assertEqual((view["status"], view["answer"]), ("Completed", "OK"))
