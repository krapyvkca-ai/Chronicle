"""Build a long first-parent history without touching developer repositories."""

import os
import subprocess
import tempfile
from pathlib import Path


def long_history(count=4100):
    base = Path(__file__).resolve().parent / "work"
    base.mkdir(exist_ok=True)
    root = Path(tempfile.mkdtemp(dir=base)) / "orbit"
    root.mkdir()
    env = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
               GIT_CEILING_DIRECTORIES=str(base))
    subprocess.run(["git", "init", "-q", "-b", "main"], cwd=root, env=env, check=True)
    commands = []
    for number in range(count):
        message = f"Change {number}"
        commands.append("commit refs/heads/main\n"
                        f"committer Test <test@example.invalid> {1700000000 + number} +0000\n"
                        f"data {len(message)}\n{message}\n\n")
    subprocess.run(["git", "fast-import", "--quiet"], cwd=root, env=env, check=True,
                   input="".join(commands).encode())
    return root


if __name__ == "__main__":
    print(long_history())
