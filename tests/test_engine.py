"""Exercise Foundation operations in disposable worktrees and bare remotes."""

import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from chronicle.controller import Session
from chronicle.git import GitError
from chronicle.operations import validate_url
from chronicle.process import public_error

WORK = Path(__file__).resolve().parent / "work"


class Sandbox(unittest.TestCase):
    def setUp(self):
        WORK.mkdir(exist_ok=True)
        tmp = tempfile.TemporaryDirectory(dir=WORK)
        self.addCleanup(tmp.cleanup)
        self.base = Path(tmp.name)
        self.root = self.base / "source"
        self.root.mkdir()
        env = patch.dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
                         GIT_CEILING_DIRECTORIES=str(self.base), GIT_AUTHOR_NAME="Test",
                         GIT_COMMITTER_NAME="Test", GIT_AUTHOR_EMAIL="test@example.invalid",
                         GIT_COMMITTER_EMAIL="test@example.invalid")
        env.start()
        self.addCleanup(env.stop)
        self.session = Session()
        self.send("init", str(self.root))
        self.repo = self.session.repo
        self.file = self.root / "story"
        self.save("original\n")

    def save(self, text):
        self.file.write_text(text)
        self.repo.git("add", "--", self.file.name)
        self.repo.commit("Snapshot")
        self.send("refresh")

    def send(self, op, value=None, fail=False):
        result = self.session.handle(dict(op=op, value=value))
        self.assertEqual(bool(result.get("error") or result.get("warning")), fail, result)
        return result


class Engine(Sandbox):
    def test_network_roundtrip(self):
        bare = self.base / "origin.git"
        subprocess.run(["git", "init", "--bare", "-q", "-b", "main", bare], check=True)
        self.send("addRemote", {"name": "origin", "url": str(bare)})
        self.assertEqual(self.send("push", "origin")["upstream"], "origin/main")
        dest = self.base / "clone"
        dest.mkdir()
        self.send("clone", {"path": str(dest), "url": str(bare)})
        self.assertEqual(self.session.repo.root, dest)
        self.save("new\n")
        self.send("open", str(self.root))
        self.assertEqual(self.send("refresh")["ahead"], 1)
        self.send("push", "origin")
        self.send("open", str(dest))
        self.assertEqual(self.send("fetch", "origin")["behind"], 1)
        (dest / "story").write_text("keep")
        self.send("pull", "origin", fail=True)
        self.assertEqual((dest / "story").read_text(), "keep")
        self.send("stash", "protected")
        self.assertEqual(self.send("pull", "origin")["behind"], 0)
        self.assertEqual((dest / "story").read_text(), "new\n")

    def test_refs_and_conflict(self):
        self.send("create", "work")
        self.send("rename", dict(old="work", name="side"))
        self.send("tag", "one")
        self.send("switch", "side")
        self.save("side\n")
        self.send("switch", "main")
        self.save("main\n")
        self.send("delete", "side", fail=True)
        result = self.send("merge", "side", fail=True)
        self.assertEqual(result["operation"], "Merge")
        self.assertEqual(result["changes"][0]["code"], "U")
        self.send("finish", fail=True)
        self.send("abort")
        self.assertEqual(self.file.read_text(), "main\n")
        self.send("merge", "side", fail=True)
        self.file.write_text("combined\n")
        self.send("stage", 0)
        self.assertFalse(self.send("finish")["operation"])
        self.send("delete", "side")

    def test_stash(self):
        self.file.write_text("modified")
        (self.root / "added").write_text("extra")
        self.assertEqual(len(self.send("stash", "save")["stashes"]), 1)
        self.send("apply", 0)
        self.assertEqual(self.file.read_text(), "modified")
        self.send("stash", "save again")
        self.assertEqual(len(self.send("pop", 0)["stashes"]), 1)
        self.assertEqual((self.root / "added").read_text(), "extra")

    def test_no_hooks_or_local_commands(self):
        hook = self.root / ".git/hooks/pre-commit"
        hook.write_text("#!/bin/sh\nexit 1\n")
        hook.chmod(0o755)
        self.save("ok")
        self.repo.git("config", "filter.test.clean", "false")
        self.send("refresh", fail=True)

    def test_errors(self):
        for url in ("ext::command", "https://user:password@example.invalid/project",
                    "https://server/project?access_token=value", "--upload-pack=bad"):
            with self.assertRaises(GitError):
                validate_url(url)
        self.assertNotIn("password", public_error("https://user:password@example.invalid"))
        self.send("addRemote", dict(name="missing", url=str(self.base / "gone")))
        self.send("fetch", "missing", fail=True)

    def test_fetch_auth_and_cancellation(self):
        from threading import Timer
        from time import monotonic

        self.send("addRemote", dict(name="sample", url="ssh://git@example.invalid/repo"))
        # Exercise the real Git SSH transport without contacting a server.
        transport = self.base / "ssh-test"
        transport.write_text("#!/bin/sh\necho 'Permission denied (publickey).' >&2\nexit 1\n")
        transport.chmod(0o755)
        with patch.dict(os.environ, GIT_SSH_COMMAND=str(transport), GIT_SSH_VARIANT="ssh"):
            self.assertIn("Permission denied", self.send("fetch", "sample", True)["error"])
            transport.write_text("#!/bin/sh\nexec sleep 8\n")
            timer = Timer(0.25, self.session.cancel.set)
            timer.start()
            start = monotonic()
            self.assertIn("Cancelled", self.send("fetch", "sample", True)["error"])
            self.assertLess(monotonic() - start, 4)
            timer.join()
            self.assertEqual(self.file.read_text(), "original\n")


class IndexTests(Sandbox):
    def test_select_lines_and_hunks(self):
        self.save("".join(f"{i}\n" for i in range(30)))
        content = self.file.read_text().replace("0\n1\n", "zero\n1\n").replace("29\n", "last\n")
        self.file.write_text(content)
        self.send("refresh")
        view = self.send("working", 0)
        self.assertTrue(view["partial"])
        row = next(i for i, line in enumerate(view["patch"]) if line[3] == "zero")
        self.send("partial", dict(index=0, row=row))
        self.assertTrue(self.repo.git("show", ":story").startswith(b"0\nzero\n"))
        self.send("working", 1)
        self.send("partial", dict(index=1, row=0))
        self.assertTrue(self.repo.git("show", ":story").startswith(b"0\n1\n"))
        view = self.send("working", 0)
        last = max(i for i, line in enumerate(view["patch"]) if line[0] == "@")
        self.send("partial", dict(index=0, row=last))
        self.assertTrue(self.repo.git("show", ":story").endswith(b"last\n"))
        self.assertEqual(self.file.read_text(), content)

    def test_rename(self):
        name = "текст с пробелами"
        self.repo.git("mv", "story", name)
        files = self.send("refresh")["changes"]
        self.assertEqual(files[0]["label"], "story → " + name)
        self.send("stage", 0)
        self.assertTrue((self.root / name).exists())
        self.assertFalse(self.repo.staged_state())
        self.repo.git("add", "-A")
        result = self.send("refresh")
        self.assertEqual(result["changes"][0]["code"], "R")
        self.assertEqual(self.send("commit", "Rename")["files"][0]["code"], "R")

    def test_reject_stale_partial(self):
        self.file.write_text("next\n")
        self.send("refresh")
        self.send("working", 0)
        self.file.write_text("later\n")
        self.send("partial", dict(index=0, row=0), True)
        self.assertEqual(self.repo.git("show", ":story"), b"original\n")

    def test_workspace(self):
        paths = [str(self.root), str(self.base / "missing")]
        self.file.write_text("saved")
        result = self.send("survey", paths)["projects"]
        self.assertEqual(result[paths[0]]["dirty"], 1)
        self.assertEqual(result[paths[0]]["branch"], "main")
        self.assertTrue(result[paths[1]]["unavailable"])


class MergeStudioTests(Sandbox):
    def conflict(self):
        self.send("create", "topic")
        self.send("switch", "topic")
        self.save("incoming\n")
        self.send("switch", "main")
        self.save("local\n")
        self.send("merge", "topic", True)
        return self.send("conflict", 0)["view"]

    def test_resolution(self):
        view = self.conflict()
        self.assertEqual([view[k] for k in ("base", "local", "incoming")],
                         ["original\n", "local\n", "incoming\n"])
        self.send("resolve", dict(index=0, text=view["result"]), True)
        self.send("resolve", dict(index=0, text="resolved\n"))
        self.assertFalse(self.repo.git("ls-files", "-u"))
        self.send("finish")
        self.assertEqual(self.repo.git("show", "HEAD:story"), b"resolved\n")

    def test_external_edit(self):
        self.conflict()
        self.file.write_text("external\n")
        self.send("resolve", dict(index=0, text="resolved"), True)
        self.assertEqual(self.file.read_text(), "external\n")


class HistoryTests(Sandbox):
    def test_comparison(self):
        base = self.repo.head()
        self.save("two\n")
        self.save("three\n")
        self.send("select", self.repo.head())
        data = self.send("compare", base)
        self.assertEqual(data["patch"][1][3], "original")
        self.assertEqual(self.send("compare", "")["patch"][1][3], "two")

    def test_mailmap(self):
        (self.root / ".mailmap").write_text("Contributor <new@example.invalid> Alias <old@example.invalid>\n")
        self.file.write_text("new\n")
        self.repo.git("add", "story")
        self.repo.commit("Change\n\nCo-authored-by: Alias <old@example.invalid>")
        self.send("refresh")
        people = self.send("contributors")["people"]
        self.assertEqual(people[0]["commits"], 2)
        self.assertEqual(people[1]["name"], "Contributor")
        self.assertEqual(people[1]["coauthored"], 1)
        self.assertEqual(people[1]["removed"], 1)
        graph = self.send("filter", {"ref":"", "author":"Contributor"})["graph"]
        self.assertEqual(len(graph["nodes"]), 1)
        self.assertEqual(graph["nodes"][0]["coauthors"], ["Contributor"])

    def test_body_search(self):
        self.file.write_text("body")
        self.repo.git("add", "story")
        self.repo.commit("Title\n\nUnique [literal] line")
        self.send("refresh")
        found = self.send("find", dict(term="[literal]", direction=-1))
        self.assertEqual(found["selected"], self.repo.head())
        self.assertTrue(self.send("find", dict(term="missing", direction=1))["miss"])

    def test_shared_tips_and_filter(self):
        self.send("create", "topic")
        view = self.send("create", "other")
        self.assertEqual(len(view["graph"]["nodes"]), 1)
        self.assertEqual(len(view["graph"]["nodes"][0]["refs"]), 3)
        self.save("next\n")
        result = self.send("filter", {"ref":"refs/heads/topic", "author":""})
        self.assertEqual(len(result["graph"]["nodes"]), 1)
        self.assertEqual(result["graph"]["headIndex"], -1)
        self.assertEqual(self.send("atHead")["graph"]["headIndex"], 1)


class SnapshotTests(Sandbox):
    def test_browse_compare_export(self):
        import zipfile

        head = self.repo.head()
        self.file.write_text("working\n")
        self.repo.git("add", "story")
        self.file.write_text("newer\n")
        original = self.repo.staged_state()
        self.send("tree", head)
        self.assertEqual(self.send("blob", 0)["blob"]["text"], "original\n")
        patch = self.send("compareFile")["historicalPatch"]
        self.assertIn(["+", "", 1, "newer"], patch)
        self.send("export", dict(folder=str(self.root), archive=False), True)
        self.send("export", dict(folder=str(self.base), archive=False))
        self.send("export", dict(folder=str(self.base), archive=False), True)
        self.assertEqual((self.base / "story").read_text(), "original\n")
        self.send("export", dict(folder=str(self.base), archive=True))
        with zipfile.ZipFile(next(self.base.glob("*.zip"))) as z:
            self.assertEqual(z.read("story"), b"original\n")
        self.assertEqual(self.repo.head(), head)
        self.assertEqual(self.repo.staged_state(), original)
        self.assertEqual(self.file.read_text(), "newer\n")


class HistoryCacheTests(Sandbox):
    def test_reopen_and_invalidate(self):
        original = self.session.cached[2]
        self.send("open", str(self.root))
        self.assertIs(self.session.cached[2], original)
        self.file.write_text("changed\n")
        self.repo.git("add", "story")
        self.repo.commit("Next")
        self.send("open", str(self.root))
        self.assertIsNot(self.session.cached[2], original)
        self.assertEqual(len(self.session.by_id), 2)
        original = self.session.cached[2]
        self.send("refresh")
        self.assertIsNot(self.session.cached[2], original)


class GuardTests(Sandbox):
    def test_large_and_binary_backoff(self):
        self.file.write_bytes(b"x" * 2_100_000 + b"\n")
        self.send("refresh")
        view = self.send("working", 0)
        self.assertFalse(view["partial"])
        self.assertIn("truncated", view["patch"][-1][3])
        self.file.write_bytes(b"\0data")
        self.assertTrue(self.send("refresh")["changes"][0]["binary"])
        self.assertFalse(self.send("working", 0)["partial"])

    def test_unicode_partial_reverse(self):
        name = "часть \t*.txt"
        path = self.root / name
        path.write_text("base\n")
        self.repo.git("add", "--", name)
        self.repo.commit("Add special name")
        path.write_text("base\nпервая\nвторая\n")
        self.send("refresh")
        self.send("stage", 0)
        view = self.send("working", 0)
        i = next(i for i, row in enumerate(view["patch"]) if row[3] == "вторая")
        self.send("partial", dict(index=0, row=i))
        self.assertEqual(self.repo.git("show", ":" + name).decode(), "base\nпервая\n")
        self.assertEqual(path.read_text(), "base\nпервая\nвторая\n")

    def test_unsafe_fetch_mapping(self):
        self.send("addRemote", {"name":"custom", "url":str(self.root)})
        self.repo.git("config", "remote.custom.fetch", "+refs/heads/*:refs/heads/*")
        self.assertIn("mapping", self.send("fetch", "custom", True)["error"])

    def test_no_accidental_overwrite_in_clone(self):
        self.send("clone", {"path":str(self.root), "url":str(self.root)}, True)
        self.assertEqual(self.file.read_text(), "original\n")

    def test_failed_refresh_preserves_session(self):
        before = self.session.changes
        self.file.write_text("outside")
        with patch("chronicle.operations.remotes", side_effect=GitError("unavailable")):
            self.send("refresh", fail=True)
        self.assertIs(before, self.session.changes)
        self.assertEqual(len(self.send("refresh")["changes"]), 1)


class PreferencesTests(Sandbox):
    def test_preferences(self):
        import shutil
        options = dict(gitPath=shutil.which("git"), cache=False, history=500)
        view = self.session.handle(dict(op="open", value=str(self.root), options=options))
        self.assertIn("elapsed", view)
        self.assertEqual(self.session.limit, 500)
        self.assertIsNone(self.session.cached)
        self.assertIn("git version", self.send("diagnostics")["version"])
        self.send("refresh")
        self.assertTrue(self.session.cached)
        self.send("clearCache")
        self.assertIsNone(self.session.cached)
        self.assertIn("error", self.session.handle(dict(op="diagnostics", options={"gitPath":"relative"})))


class AgentCreditsTests(Sandbox):
    def test_match_contact_and_trailer_not_prose(self):
        trailer = "Codex <267193182+codex@users.noreply.github.com>"
        for message in ("Mention " + trailer, "Same name\n\nCo-authored-by: Codex <other@example.invalid>",
                        "Explicit\n\nCo-authored-by: " + trailer):
            self.file.write_text(message)
            self.repo.git("add", "story")
            self.repo.commit(message)
        nodes = self.send("refresh")["graph"]["nodes"]
        self.assertEqual([c["codex"] for c in nodes], [False, False, False, True])
        people = self.send("contributors")["people"]
        self.assertEqual(len(people), 3)
        person = next(p for p in people if p["codex"])
        query = dict(ref="", author="Codex", contact=person["contact"])
        for role in ("all", "coauthor", "codex"):
            nodes = self.send("filter", dict(query, role=role))["graph"]["nodes"]
            self.assertEqual([c["title"] for c in nodes], ["Explicit"])
        self.assertFalse(self.send("filter", dict(query, role="author"))["graph"]["nodes"])


class NexusRegressionTests(Sandbox):
    def test_older_search_preserves_failed_window(self):
        self.save("two\n")
        self.save("three\n")
        self.session.limit = self.session.chunk = 1
        previous = self.send("refresh")
        self.assertTrue(self.send("findOlder", "absent")["miss"])
        self.assertEqual(self.session.selected, previous["selected"])
        self.assertEqual(self.session.offset, 0)
        result = self.send("findOlder", "Snapshot")
        self.assertEqual(result["offset"], 1)
        self.assertEqual(result["selected"], self.repo.git("rev-parse", "HEAD^").decode().strip())

    def test_add_add_resolution(self):
        self.file = self.root / "both"
        self.send("create", "topic")
        self.send("switch", "topic")
        self.save("incoming\n")
        self.send("switch", "main")
        self.save("local\n")
        self.send("merge", "topic", True)
        view = self.send("conflict", 0)["view"]
        self.assertTrue(view["addedBoth"])
        self.assertEqual(view["base"], "")
        self.send("resolve", dict(index=0, text="kept\n"))
        self.send("finish")
        self.assertEqual(self.repo.git("show", "HEAD:both"), b"kept\n")

    def test_canonical_unicode_worktree(self):
        alias = self.base / "ссылка с пробелами"
        alias.symlink_to(self.root)
        self.assertEqual(self.send("open", str(alias))["path"], str(self.root))
