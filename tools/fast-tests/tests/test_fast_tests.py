"""python3 -m unittest tests.test_fast_tests   (from fast-tests). The "specs" here are Python in disguise: no Lune needed."""
import contextlib
import io
import pathlib
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import fast_tests  # noqa: E402

GOOD = '"""\n-- needs: data.txt\n"""\nprint("2 passed, 0 failed")\n'


class Runner(unittest.TestCase):
    def setUp(self):
        self.box = tempfile.TemporaryDirectory()
        self.addCleanup(self.box.cleanup)
        self.root = pathlib.Path(self.box.name)
        subprocess.run(["git", "init", "-q"], cwd=self.root, check=True)
        self.write("data.txt", "one")
        self.write("a.spec.luau", GOOD)
        self.write("b.spec.luau", 'print("1 passed, 0 failed")\n')

    def write(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def go(self, *more):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = fast_tests.main([str(self.root), "--here", "--command", sys.executable + " {spec}", *more])
        return code, out.getvalue()

    def test_stands_until_a_file_it_goes_by_changes(self):
        self.assertIn("3 passed (0 of them", self.go()[1])
        self.assertIn("3 passed (3 of them", self.go()[1])
        self.write("data.txt", "two")
        self.assertIn("3 passed (1 of them", self.go()[1])
        self.assertIn("3 passed (0 of them", self.go("--all")[1])

    def test_a_red_spec_stays_red(self):
        self.write("b.spec.luau", 'print("1 passed, 1 failed"); raise SystemExit(1)\n')
        for _ in range(2):  # a failure is never remembered as done
            code, said = self.go()
            self.assertEqual(code, 1)
            self.assertIn("FAIL", said)

    def test_nothing_passed_is_a_failure(self):
        self.write("b.spec.luau", 'print("0 passed, 0 failed")\n')
        self.assertEqual(self.go()[0], 1)
        self.assertEqual(fast_tests.main([str(self.root / ".git")]), 1)

    def test_a_file_saved_during_the_run_is_not_counted_as_tested(self):
        self.write("a.spec.luau", GOOD + 'open("data.txt", "a").write("!")\n')
        self.go()
        self.write("data.txt", "one")  # as it was when the run began: still not proven
        self.assertIn("(1 of them stand", self.go()[1])

    def test_why_names_the_file_and_runs_nothing(self):
        self.go()
        self.write("data.txt", "two")
        said = self.go("--why")[1]
        self.assertIn("a.spec.luau: data.txt", said)
        self.assertIn("1 would run, 1 stand", said)

    def test_follows_what_is_required(self):
        self.write("x/one.spec.luau", 'local A = require("../lib/A")\n')
        self.write("lib/A.luau", 'return require("./B")\n')
        self.write("lib/B/init.luau", 'return require("@self/C")\n')
        self.write("lib/B/C.luau", "return 1\n")
        files = {str(p.relative_to(self.root.resolve())) for p in fast_tests.goes_by(self.root / "x/one.spec.luau", self.root)}
        self.assertEqual(files, {"x/one.spec.luau", "lib/A.luau", "lib/B/init.luau", "lib/B/C.luau"})


if __name__ == "__main__":
    unittest.main()
