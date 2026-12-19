"""Integration coverage using isolated, disposable local repositories."""

import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from chronicle.controller import Session
from chronicle.diff import rows
from chronicle.git import GitError, Repository
from chronicle.graph import layout
from chronicle.models import Commit

WORK = Path(__file__).resolve().parent / "work"


class GitTests(unittest.TestCase):
    def setUp(self):
        WORK.mkdir(exist_ok=True)
        tmp = tempfile.TemporaryDirectory(dir=WORK)
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        env = patch.dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
                         GIT_CEILING_DIRECTORIES=str(WORK), GIT_AUTHOR_NAME="Test",
                         GIT_COMMITTER_NAME="Test", GIT_AUTHOR_EMAIL="test@example.invalid",
                         GIT_COMMITTER_EMAIL="test@example.invalid")
        env.start()
        self.addCleanup(env.stop)
        self.repo = Repository(self.root, initialize=True)

    def add(self, name="a.txt", text="one\n", title="First"):
        (self.root / name).write_text(text)
        self.repo.git("add", "--", name)
        self.repo.commit(title)
        return self.repo.head()

    def history(self, limit=4000):
        return self.repo.history(self.repo.head(), self.repo.refs(), limit)

    def test_empty(self):
        self.assertEqual(self.repo.branch(), "main")
        self.assertEqual(self.repo.head(), "")
        self.assertEqual(self.history(), ([], False))
        self.assertFalse(self.repo.changes())
        self.assertEqual(layout([], "")["headIndex"], -1)
        self.assertEqual(Session().handle({"op": "open", "value": self.root})["files"], [])

    def test_unborn_stage_and_unstage(self):
        p = self.root / "pending"
        p.write_text("draft\n")
        f, = self.repo.changes()
        self.assertEqual(f.code, "?")
        self.assertIn(b"+draft", self.repo.patch(f))
        self.repo.stage(f)
        staged, = self.repo.changes()
        self.assertEqual(staged.area, "staged")
        self.assertEqual(staged.added, 1)
        self.repo.stage(staged)
        self.assertEqual(self.repo.changes()[0].code, "?")
        self.assertEqual(p.read_text(), "draft\n")

    def test_linear_and_root(self):
        ids = [self.add(text=f"{i}\n", title=f"Step {i}") for i in range(5)]
        commits, more = self.history()
        self.assertFalse(more)
        self.assertEqual([c.oid for c in commits], ids)
        self.assertEqual([n["lane"] for n in layout(commits, ids[-1])["nodes"]], [0]*5)
        files, _ = self.repo.details(commits[0])
        self.assertEqual(files[0].added, 1)
        self.assertIn(b"+0", self.repo.patch(files[0], commits[0]))
        self.assertTrue(self.history(2)[1])
        self.assertEqual(len(self.history(2)[0]), 2)

    def test_branch_and_merge(self):
        self.add()
        self.repo.create("topic")
        self.repo.switch("topic")
        topic = self.add("topic.txt")
        self.repo.switch("main")
        main = self.add("main.txt")
        self.repo.git("merge", "--no-ff", "topic", "-m", "Merge")
        self.repo.git("tag", "-a", "v1", "-m", "First tag")
        history, _ = self.history()
        graph = layout(history, self.repo.head())
        self.assertEqual(history[-1].parents, [main, topic])
        self.assertIn("tag: v1", history[-1].refs)
        self.assertEqual(graph["lanes"], 2)
        self.assertEqual(sum(e[2] for e in graph["edges"]), 1)
        files, _ = self.repo.details(history[-1])
        self.assertEqual([f.path for f in files], [b"topic.txt"])
        self.assertIn(b"+one", self.repo.patch(files[0], history[-1]))

    def test_detached(self):
        root = self.add()
        self.add("next")
        self.repo.git("switch", "--detach", root)
        oid = self.add("other")
        self.assertEqual(self.repo.branch(), "")
        commits, _ = self.history()
        graph = layout(commits, oid)
        self.assertEqual(commits[graph["headIndex"]].oid, oid)
        self.assertEqual(commits[graph["headIndex"]].lane, 0)
        self.assertEqual(len(commits), 3)

    def test_unrelated(self):
        self.add()
        self.repo.git("switch", "--orphan", "separate")
        self.add("separate")
        commits, _ = self.history()
        graph = layout(commits, self.repo.head())
        self.assertEqual(graph["lanes"], 2)
        self.assertFalse(graph["edges"])

    def test_partial_staging(self):
        self.add()
        file = self.root / "a.txt"
        file.write_text("two\n")
        self.repo.stage(self.repo.changes()[0])
        file.write_text("three\n")
        unstaged, staged = self.repo.changes()
        self.assertIn(b"+two", self.repo.patch(staged))
        self.assertIn(b"+three", self.repo.patch(unstaged))
        self.repo.stage(staged)
        self.assertEqual(file.read_text(), "three\n")
        self.assertEqual(self.repo.changes()[0].area, "unstaged")

    def test_literal_names_and_binary(self):
        names = [b"-a", b"*", b"bad\xff", b":(glob)*", b"a\tb\nc ", "путь с пробелами".encode()]
        for name in names:
            (self.root / os.fsdecode(name)).write_bytes(b"data\n")
        for name in names:
            entry = next(f for f in self.repo.changes() if f.path == name)
            self.assertEqual(entry.area, "unstaged")
            self.assertIn(b"+data", self.repo.patch(entry))
            self.repo.stage(entry)
        self.repo.commit("Odd paths")
        history, _ = self.history()
        files, _ = self.repo.details(history[0])
        self.assertCountEqual([f.path for f in files], names)
        self.add("image")
        (self.root / "image").write_bytes(b"\0binary")
        f, = self.repo.changes()
        self.assertTrue(f.binary)
        self.assertIn(b"Binary files", self.repo.patch(f))

    def test_diff_lines(self):
        self.add(text="before\nkeep\n")
        self.add(text="after\nkeep\nmore\n", title="Edit\n\nDetails")
        c = self.history()[0][-1]
        files, body = self.repo.details(c)
        self.assertEqual(body, "Details")
        self.assertEqual((files[0].added, files[0].removed), (2, 1))
        patch_rows = rows(self.repo.patch(files[0], c))
        self.assertEqual(patch_rows[1:], [["-", 1, "", "before"], ["+", "", 1, "after"],
                                         [" ", 2, 2, "keep"], ["+", "", 3, "more"]])

    def test_errors(self):
        with self.assertRaises(GitError):
            Repository(self.root, initialize=True)
        with self.assertRaises(GitError):
            self.repo.commit("  ")
        with self.assertRaises(GitError):
            self.repo.commit("No staged files")
        with self.assertRaises(GitError):
            self.repo.create("bad branch")
        with self.assertRaises(GitError):
            self.repo.switch("--discard-changes")
        with patch.dict(os.environ, PATH=""):
            with self.assertRaisesRegex(GitError, "Git"):
                self.repo.head()

    def test_switch_conflict_preserves_local_file(self):
        self.add()
        self.repo.create("stable")
        self.add(text="next\n")
        (self.root / "a.txt").write_text("work\n")
        with self.assertRaises(GitError):
            self.repo.switch("stable")
        self.assertEqual((self.root / "a.txt").read_text(), "work\n")

    def test_stale_index(self):
        session = Session()
        self.add()
        session.handle(dict(op="open", value=self.root))
        (self.root / "other").write_text("do not commit")
        self.repo.git("add", "other")
        result = session.handle(dict(op="commit", value="Stale"))
        self.assertIn("index changed", result["error"])
        self.assertEqual(self.repo.head(), session.head)

    def test_orphan_init_and_refresh(self):
        other = self.root / "sub"
        other.mkdir()
        session = Session()
        result = session.handle(dict(op="init", value=other))
        self.assertIn("error", result)
        self.assertFalse((other / ".git").exists())
        with tempfile.TemporaryDirectory(dir=WORK) as folder:
            result = session.handle(dict(op="init", value=folder))
            self.assertEqual(result["branch"], "main")
            self.assertFalse(result["graph"]["nodes"])
            self.assertEqual(session.handle(dict(op="refresh"))["head"], "")

    def test_session(self):
        session = Session()
        def send(op, value=None):
            result = session.handle(dict(op=op, value=value))
            self.assertNotIn("error", result)
            return result
        (self.root / "note").write_text("1\n")
        send("open", self.root)
        self.assertIn(["+", "", 1, "1"], send("working", 0)["patch"])
        self.assertEqual(send("stage", 0)["changes"][0]["area"], "staged")
        head = send("commit", "Genesis")["head"]
        self.assertTrue(head)
        send("create", "next")
        self.assertEqual(send("switch", "next")["branch"], "next")
        self.assertEqual(send("select", head)["files"][0]["path"], "note")
        self.repo.switch("main")
        self.assertIn("error", session.handle(dict(op="create", value="stale")))


class LayoutTests(unittest.TestCase):
    @staticmethod
    def make(i, *parents):
        return Commit(str(i), list(map(str, parents)), "A", "", "Test")

    def test_octopus(self):
        nodes = [self.make(0), self.make(1, 0), self.make(2, 0), self.make(3, 0),
                 self.make(4, 1, 2, 3)]
        graph = layout(nodes, "4")
        self.assertEqual(graph["lanes"], 3)
        self.assertEqual(len(graph["edges"]), 6)
        self.assertTrue(all(left < right for left, right, _ in graph["edges"]))
        self.assertEqual(graph["headIndex"], 4)

    def test_large_history_and_long_edge(self):
        nodes = [self.make(i, i-1) for i in range(20000)]
        nodes[-1].parents.append("0")
        graph = layout(nodes, "19999")
        self.assertEqual(len(graph["edges"]), 19999)
        self.assertEqual(graph["longEdges"], [[0, 19999, True]])
        self.assertLessEqual(max(map(len, graph["bins"])), 65)
