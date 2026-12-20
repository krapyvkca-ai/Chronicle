"""Build a local, fully functional history for screenshot tests."""

import os
import subprocess
import tempfile
from pathlib import Path


def fixture(conflict=False):
    base = Path(__file__).resolve().parent / "work"
    base.mkdir(exist_ok=True)
    root = Path(tempfile.mkdtemp(dir=base)) / "atlas"
    root.mkdir()
    env = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
               GIT_CEILING_DIRECTORIES=str(base))
    def git(*args):
        subprocess.run(["git", *args], env=env, cwd=root, capture_output=True, check=True)

    def commit(day, title, file, text):
        (root / file).write_text(text)
        git("add", "--", file)
        date = f"2026-05-{day:02d}T14:30:00+00:00"
        env.update(GIT_AUTHOR_DATE=date, GIT_COMMITTER_DATE=date)
        git("commit", "-m", title)

    git("init", "-b", "main")
    git("config", "user.name", "Atlas Contributors")
    git("config", "user.email", "atlas@example.invalid")
    commit(1, "Start Atlas", "README.md", "# Atlas\n")
    commit(2, "Add map view", "map.py", "def draw(view):\n    return view.render()\n")
    git("tag", "v0.1")
    git("switch", "-c", "layers")
    commit(3, "Group layers\n\nCo-authored-by: Map Reviewer <review@example.invalid>", "layers.py", "layers = {}\n")
    git("switch", "main")
    commit(4, "Add shortcuts", "keys.py", 'shortcuts = {"M": "Map"}\n')
    git("switch", "layers")
    commit(5, "Cache tiles", "tiles.py", "cache = {}\n")
    git("switch", "main")
    git("merge", "--no-ff", "layers", "-m", "Merge layers")
    git("tag", "v0.2")
    git("switch", "-c", "palette")
    commit(6, "Tune contrast", "theme.py", "ink = '#303547'\n")
    git("switch", "main")
    commit(7, "Scale map labels", "map.py",
           'DEFAULT_ZOOM = 12\n\n\ndef draw(view, zoom=DEFAULT_ZOOM):\n'
           '    scale = max(1, zoom / DEFAULT_ZOOM)\n    view.scale_labels(scale)\n    return view.render()\n')
    if conflict:
        git("switch", "-c", "labels")
        commit(8, "Increase label size", "labels.py", "size = 14\n")
        git("switch", "-c", "compact")
        commit(9, "Use small labels", "labels.py", "size = 10\n")
        git("switch", "labels")
        commit(10, "Improve legibility", "labels.py", "size = 16\n")
        result = subprocess.run(["git", "merge", "compact"], cwd=root, env=env, capture_output=True)
        assert result.returncode == 1
        return root
    (root/"keys.py").write_text('shortcuts = {\n    "M": "Map",\n    "L": "Layers",\n    "/": "Search",\n}\n')
    (root/"README.md").write_text("# Atlas\n\nOffline maps.\n")
    git("add", "README.md")
    (root/"search.py").write_text('def find(query):\n    return query.strip()\n')
    return root


if __name__ == "__main__":
    import sys
    print(fixture("--conflict" in sys.argv))
