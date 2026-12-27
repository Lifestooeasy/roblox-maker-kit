"""One planted find of each kind must be found; a clean folder must pass; "could not look" is never 0.

Every fake secret is glued together at run time, so this file itself passes the check."""
import contextlib, gzip, io, os, shutil, struct, sys, tempfile, unittest, zipfile, zlib

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import leak_check as lc  # noqa: E402

ALNUM = ("aB3dE5gH7jK9mN1p" + "Q2rS4tU6vW8xY0zA") * 3
MAIL = "some.one" + "@" + "mail-provider.net"
HOME = "/Us" + "ers/" + "jdoe/notes"
NUM = "4815" + "162342"

PLANTS = [
    ("github-token", "gh" + "p_" + ALNUM[:36]),
    ("github-token", "github" + "_pat_" + ALNUM[:40]),
    ("aws-key", "AK" + "IA" + "ABCDEFGH23456789"),
    ("google-key", "AI" + "za" + ALNUM[:35]),
    ("slack-token", "xo" + "xb-" + "123456-abcdefABCDEF"),
    ("openai-key", "s" + "k-proj-" + ALNUM[:48]),
    ("anthropic-key", "s" + "k-ant-" + ALNUM[:40]),
    ("roblox-cookie", "_|WARN" + "ING:-DO-NOT-SHARE-THIS.--abc|_" + ALNUM),
    ("roblox-api-key", "x-api" + "-key: " + ALNUM[:48]),
    ("private-key", "-----BEGIN RSA PRIV" + "ATE KEY-----"),
    ("password", "pass" + "word = 'hunter2hunter'"),
    ("password", "DB_PASS" + "WORD=s3cretvalue"),
    ("long-random", "value " + ALNUM[:44]),
    ("email", "write to " + MAIL),
    ("home-folder", "open " + HOME),
    ("home-folder", "open /ho" + "me/jdoe/x"),
    ("home-folder", "open C:" + "\\Us" + "ers\\jdoe\\x"),
    ("roblox-id", "placeId = " + NUM),
    ("private-word", "made for Zebra" + "corn today"),
]

CLEAN = """Publish to YOUR_PLACE_ID. Set password = "YOUR_PASSWORD" first. token = os.environ["TOKEN"]
Paths like /Users/... or /home/<you>/ are fine, so is https://site.test/home/about and you@example.com.
Money cap 1000000000, pi 3.14159265358979, hash 3f2a9c1e5b7d4a6f8e0c2b4d6f8a0c2e4b6d8f0a
tools/studio-kit/luau/ops/gui_probe.luau  getUserInputServiceForTheNewThing2026Version
"""


class Case(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.outside = tempfile.mkdtemp()
        self.words = self.write("words.txt", "# private\nzebra" + "corn\n", self.outside)
        self.env = os.environ.pop("LEAK_LIST", None)

    def tearDown(self):
        shutil.rmtree(self.root)
        shutil.rmtree(self.outside)
        if self.env is not None:
            os.environ["LEAK_LIST"] = self.env

    def write(self, rel, data, base=None):
        p = os.path.join(base or self.root, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "wb") as f:
            f.write(data.encode() if isinstance(data, str) else data)
        return p

    def run_check(self, *extra):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            rc = lc.main([self.root] + list(extra))
        return rc, out.getvalue()

    def kinds(self, private=("zebra" + "corn",)):
        found, errors = lc.scan(self.root, list(private))
        self.assertEqual(errors, [])
        return {(f[0], f[2]) for f in found}

    def test_each_kind_is_found_and_masked(self):
        for i, (_, text) in enumerate(PLANTS):
            self.write("f%02d.txt" % i, "first line\n" + text + "\n")
        got = self.kinds()
        for i, (kind, text) in enumerate(PLANTS):
            self.assertIn(("f%02d.txt" % i, kind), got, kind)
        rc, out = self.run_check("--private-list", self.words)
        self.assertEqual(rc, 1)
        self.assertIn("f00.txt:2: github-token", out)
        for secret in (ALNUM[:36], "hunter2hunter", "s3cretvalue", MAIL, "jdoe", NUM, "corn today", "zebra" + "corn"):
            self.assertNotIn(secret, out)

    def test_clean_folder_passes(self):
        self.write("a.md", CLEAN)
        self.write("pic.png", b"\x89PNG\r\n\x1a\n" + os.urandom(0))
        rc, out = self.run_check("--private-list", self.words)
        self.assertEqual(rc, 0, out)

    def test_names_of_files_and_folders(self):
        self.write("for-" + MAIL + "/x.txt", "ok")
        self.write("shot-" + NUM + ".txt", "ok")
        kinds = {k for _, k in self.kinds()}
        self.assertEqual(kinds, {"email", "roblox-id"})
        rc, out = self.run_check()
        self.assertNotIn(MAIL, out)
        self.assertNotIn(NUM, out)

    def test_inside_pictures_and_packed_files(self):
        exif = b"\xff\xd8\xff\xe1\x00\x40Exif\x00\x00" + HOME.encode() + b"\x00\xff\xd9"
        self.write("exif.jpg", exif)
        self.write("wide.bin", b"\0\x01" + HOME.encode("utf-16-le") + b"\x01\0")
        chunk = b"Comment\0\0" + zlib.compress(HOME.encode())
        self.write("text.png", b"\x89PNG\r\n\x1a\n" + struct.pack(">I", len(chunk)) + b"zTXt" + chunk + b"\0\0\0\0")
        self.write("log.gz", gzip.compress(HOME.encode()))
        z = io.BytesIO()
        with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as f:
            f.writestr("inner.txt", HOME)
        self.write("pack.zip", z.getvalue())
        raw = HOME.encode()
        block = bytes([0xF0, len(raw) - 15]) + raw  # LZ4: literals only
        head = b"<roblox!" + b"\0" * 24
        self.write("place.rbxl", head + b"PROP" + struct.pack("<III", len(block), len(raw), 0) + block)
        got = self.kinds()
        for rel in ("exif.jpg", "wide.bin", "text.png", "log.gz", "pack.zip", "place.rbxl"):
            self.assertIn((rel, "home-folder"), got, rel)

    def test_lz4_copies(self):
        self.assertEqual(lc.lz4_block(bytes([0x32]) + b"abc" + bytes([3, 0]), 9), b"abc" * 3)

    def test_allow_file_needs_a_reason_and_allows_only_that_find(self):
        self.write("a.txt", MAIL + "\n" + HOME + "\n")
        rc, out = self.run_check()
        ident = [l for l in out.splitlines() if ": email" in l][0].split("id=")[1]
        allow = self.write("allow.txt", "a.txt | email | %s | public contact\n" % ident, self.outside)
        rc, out = self.run_check("--allow", allow)
        self.assertEqual(rc, 1)
        self.assertNotIn(": email", out)
        self.assertIn(": home-folder", out)
        self.write("allow.txt", "a.txt | email | * |\n", self.outside)
        self.assertEqual(self.run_check("--allow", allow)[0], 2)

    def test_could_not_look_is_2(self):
        self.write("a.txt", "fine")
        self.assertEqual(self.run_check("--private-list", os.path.join(self.outside, "none"))[0], 2)
        inside = self.write("words.txt", "abcdef\n")
        self.assertEqual(self.run_check("--private-list", inside)[0], 2)
        os.remove(inside)
        with contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(lc.main([os.path.join(self.root, "missing")]), 2)
        self.write("z.rbxl", b"<roblox!" + b"\0" * 24 + b"PROP" + struct.pack("<III", 4, 9, 0) + b"\x28\xb5\x2f\xfd")
        self.assertEqual(self.run_check()[0], 2)

    def test_list_from_variable(self):
        self.write("a.txt", "Zebra" + "corn\n")
        os.environ["LEAK_LIST"] = self.words
        try:
            self.assertEqual(self.run_check()[0], 1)
        finally:
            del os.environ["LEAK_LIST"]


if __name__ == "__main__":
    unittest.main()
