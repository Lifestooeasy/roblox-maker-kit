import json
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from pathlib import Path

import check
import serve

HERE = Path(__file__).resolve().parent.parent
PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 20


def broken(question):
    with tempfile.TemporaryDirectory() as folder:
        (Path(folder) / "questions.json").write_text(json.dumps({"questions": question if isinstance(question, list) else [question]}))
        return " | ".join(check.faults(folder))


class Check(unittest.TestCase):
    def test_the_example_is_clean(self):
        self.assertEqual(check.faults(HERE / "page"), [])

    def test_each_fault_is_found(self):
        ok = {"id": "a", "ask": "Which?", "options": ["x", "y"]}
        self.assertEqual(broken(ok), "")
        for change, word in [({"id": "Not An Id"}, "an id is"), ({"ask": ""}, "nothing is asked"), ({"options": ["x"]}, "two to five"),
                             ({"options": ["x", "x"]}, "twice"), ({"pick": "z"}, "not one of"), ({"about": "money", "pick": "x"}, "never gets a pick"),
                             ({"about": "setting", "pick": "x"}, "never gets a pick"), ({"ask": "A pass for 99 Robux?", "pick": "x"}, "names an amount"),
                             ({"media": [{"file": "no.png", "caption": "c"}]}, "there is no file")]:
            self.assertIn(word, broken({**ok, **change}), change)
        self.assertIn("there twice", broken([ok, ok]))
        self.assertIn("group them", broken([{**ok, "id": f"q{n}"} for n in range(21)]))


class Server(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        root = Path(self.folder.name)
        (root / "index.html").write_text("page")
        self.server = serve.server(root, 0)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.url = f"http://127.0.0.1:{self.server.server_address[1]}"
        self.root = root

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.folder.cleanup()

    def ask(self, route, body=None, headers=None):
        try:
            with urllib.request.urlopen(urllib.request.Request(self.url + route, data=body, headers=headers or {})) as r:
                return r.status, r.read()
        except urllib.error.HTTPError as e:
            return e.code, b""

    def test_saved_and_read_back_the_newest_wins(self):
        def body(choice, at):
            return json.dumps({"answers": {"a": {"choice": choice, "at": at}}}).encode()
        self.assertEqual(self.ask("/answers", body("x", 1))[0], 200)
        self.assertEqual(self.ask("/autosave", body("y", 2))[0], 200)
        self.assertEqual(json.loads(self.ask("/state")[1])["a"]["choice"], "y")
        self.assertEqual(self.ask("/answers", body("z", 3))[0], 200)
        self.assertEqual(json.loads(self.ask("/state")[1])["a"]["choice"], "z")

    def test_what_is_refused(self):
        self.assertEqual(self.ask("/")[1], b"page")
        self.assertEqual(self.ask("/answers", b"no json")[0], 400)
        self.ask("/answers", json.dumps({"answers": {}}).encode())
        sent = next((self.root / "answers").glob("answers-*.json"))
        self.assertEqual(self.ask(f"/answers/{sent.name}")[0], 404)
        self.assertEqual(self.ask("/%2e%2e/%2e%2e/etc/hosts")[0], 404)
        self.assertEqual(self.ask("/shot?card=a", b"not a picture")[0], 415)
        self.assertEqual(self.ask("/state", headers={"Host": "elsewhere.example"})[0], 403)
        self.assertEqual(self.ask("/answers", b"{}", {"Origin": "https://elsewhere.example"})[0], 403)

    def test_a_screenshot(self):
        code, said = self.ask("/shot?card=../../a", PNG)
        self.assertEqual(code, 200)
        path = self.root / json.loads(said)["path"]
        self.assertEqual(path.read_bytes(), PNG)
        self.assertTrue(path.resolve().is_relative_to((self.root / "answers" / "shots").resolve()))


if __name__ == "__main__":
    unittest.main()
