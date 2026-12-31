"""python3 -m unittest tests.test_before_publish   (from before-publish). Each reason is made to happen once."""
import os
import pathlib
import subprocess
import sys
import tempfile
import time
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from before_publish import look  # noqa: E402


class Look(unittest.TestCase):
    def setUp(self):
        box = tempfile.TemporaryDirectory()
        self.addCleanup(box.cleanup)
        self.root = pathlib.Path(box.name)
        self.git("init", "-q", "-b", "main")
        self.write("src/Config.luau", "return { TestTools = false, SAVE_VERSION = 4 }\n")
        self.commit("first")
        self.git("tag", "live-1")
        self.write("src/New.luau", "return 1\n")
        self.commit("second")
        self.write("game.rbxl", "place")
        self.write("run.txt", "3 passed, 1 failed\n40 passed, 0 failed\n")

    def git(self, *words):
        subprocess.run(["git", "-c", "user.name=a", "-c", "user.email=a@example.com", *words], cwd=self.root, check=True, capture_output=True)

    def write(self, name, text):
        path = self.root / name
        path.parent.mkdir(exist_ok=True)
        path.write_text(text)

    def commit(self, said):
        self.git("add", "src")
        self.git("commit", "-q", "-m", said)

    def ask(self, **more):
        return " | ".join(look(self.root, "game.rbxl", "run.txt", **{"least": 40, "never": [r"TestTools *= *true"], "must": [r"SAVE_VERSION *= *4"], **more}))

    def test_yes(self):
        self.assertEqual(self.ask(), "")

    def test_live_version_is_missing(self):
        self.git("checkout", "-q", "-b", "side", "live-1")
        self.write("src/Side.luau", "return 2\n")
        self.commit("side")
        self.git("tag", "live-2", "main")
        self.assertIn("live-2 is live, and this version does not contain it", self.ask())

    def test_not_committed(self):
        self.write("src/New.luau", "return 2\n")
        self.assertIn("not committed", self.ask())

    def test_old_files(self):
        old = time.time() - 9999
        for name in ("game.rbxl", "run.txt"):
            os.utime(self.root / name, (old, old))
        self.assertEqual(self.ask().count("older than the last commit"), 2)

    def test_tests(self):
        self.assertIn("only 40 passed", self.ask(least=41))
        self.write("run.txt", "39 passed, 1 failed\n")
        self.assertIn("1 failed", self.ask())
        self.write("run.txt", "starting ...\n")
        self.assertIn("did not come to its end", self.ask())

    def test_words(self):
        self.write("src/Config.luau", "return { TestTools = true, SAVE_VERSION = 3 }\n")
        self.commit("oops")
        said = self.ask()
        self.assertIn("Config.luau holds", said)
        self.assertIn("nowhere in src", said)

    def test_first_version_ever(self):
        self.git("tag", "-d", "live-1")
        self.assertIn("no tag", self.ask())
        self.assertEqual(self.ask(live="none"), "")


if __name__ == "__main__":
    unittest.main()
