"""watch_builders.sh with made-up logs: old, fresh, finished and missing ones."""
import os, shutil, subprocess, tempfile, time, unittest

SCRIPT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "watch_builders.sh")


class Watch(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp()

    def tearDown(self):
        shutil.rmtree(self.d)

    def log(self, agent, minutes):
        p = os.path.join(self.d, agent + ".output")
        open(p, "w").close()
        then = time.time() - minutes * 60 - 5
        os.utime(p, (then, then))

    def watch(self, *agents, wait=20, **env):
        return subprocess.run([SCRIPT, self.d] + list(agents), capture_output=True, text=True, timeout=wait,
                              env=dict(os.environ, **env))

    def test_stuck_is_said_and_the_watch_goes_on(self):
        self.log("a", 8)
        with self.assertRaises(subprocess.TimeoutExpired) as c:
            self.watch("a=shop", wait=2, EVERY="30")
        self.assertIn(b"shop: nothing for 8 minutes", c.exception.stdout)

    def test_ends_when_all_are_done(self):
        self.log("a", 45)
        self.log("b", 0)
        open(os.path.join(self.d, "b.done"), "w").close()
        r = self.watch("a=shop", "b=map", EVERY="1")
        self.assertEqual((r.returncode, r.stdout.strip()), (0, "nobody works any more"))

    def test_wrong_folder_is_not_success(self):
        r = self.watch("zz=shop")
        self.assertEqual(r.returncode, 2)
        self.assertNotIn("nobody works", r.stdout)


if __name__ == "__main__":
    unittest.main()
