"""Build a local Nexus candidate from Git's archive of a clean HEAD. No publishing."""

import gzip
import hashlib
import platform
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
TAG = "Chronicle-0.3.0-prealpha"


def git(*args, **kwargs):
    return subprocess.check_output(["git", *args], cwd=ROOT, **kwargs).decode().strip()


def main():
    if git("status", "--porcelain"):
        sys.exit("Commit or set aside local changes before packaging.")
    revision = git("rev-parse", "HEAD")
    target = ROOT / "dist" / "Nexus"
    target.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        workspace = Path(tmp)
        source = workspace / (TAG + "-source.tar.gz")
        git("archive", "--format=tar.gz", "--prefix=" + TAG + "/", "-o", str(source), revision)
        with gzip.open(source) as stream:
            if git("get-tar-commit-id", input=stream.read(1024)) != revision:
                sys.exit("Archive revision mismatch")
        subprocess.run(["tar", "-xzf", source], cwd=workspace, check=True)
        tree = workspace / TAG
        subprocess.run([sys.executable, "-I", "-c",
                        "import sys; sys.path.insert(0, 'scripts'); import bundle; bundle.main(sys.argv[1])",
                        revision], cwd=tree, check=True)
        binary = tree / "dist" / (TAG + "-linux-" + platform.machine())
        with ZipFile(binary) as app:
            if app.read("REVISION").decode().strip() != revision or app.testzip():
                sys.exit("Damaged application archive")
            for file in (tree / "chronicle").glob("*.py"):
                if app.read("chronicle/" + file.name) != file.read_bytes():
                    sys.exit("Source mismatch for " + file.name)
        if revision != git("rev-parse", "HEAD"):
            sys.exit("HEAD changed during packaging")
        sums = []
        for file in (binary, source):
            shutil.copy2(file, target / file.name)
            sums.append(hashlib.sha256(file.read_bytes()).hexdigest() + "  " + file.name)
        (target / "SHA256SUMS").write_text("\n".join(sums) + "\n")
        notes = (tree / "docs" / "RELEASE.md").read_text()
        (target / "RELEASE.md").write_text(notes + "\nSource commit `" + revision + "`.\n")
        subprocess.run(["sha256sum", "-c", "SHA256SUMS"], cwd=target, check=True)
        print(revision, target)


if __name__ == "__main__":
    main()
