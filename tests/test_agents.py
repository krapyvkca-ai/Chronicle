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
