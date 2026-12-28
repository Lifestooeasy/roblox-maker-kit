"""gate.py without any model: what it hands to the judge."""
import tempfile
import unittest
from pathlib import Path

from PIL import Image

import gate
import judge


class Gate(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.shot = Path(self.folder.name) / "sheet.png"
        Image.new("RGBA", (800, 400), (200, 40, 40, 255)).save(self.shot)

    def tearDown(self):
        self.folder.cleanup()

    def controls(self, kind):
        cmd = gate.command(kind, [self.shot], self.folder.name)
        found = [cmd[i + 1] for i, a in enumerate(cmd) if a == "--control"]
        for path in found:
            self.assertTrue(Path(path).is_file(), path)
        return [Path(p).name for p in found]

    def test_each_kind_has_its_planted_pictures(self):
        self.assertEqual(self.controls("screen"), ["planted_casino.png"])
        self.assertEqual(self.controls("ad"), ["planted_promise.png", "planted_casino.png"])
        self.assertEqual(self.controls("icons"), ["planted_cut_0.png", "planted_casino.png"])
        self.assertEqual(Image.open(Path(self.folder.name) / "planted_cut_0.png").size, (700, 200))

    def test_the_contracts_have_their_lines(self):
        for kind, lines in (("screen", 5), ("ad", 6), ("icons", 5)):
            self.assertEqual(len(judge.parse_contract(str(gate.HERE / "contracts" / f"{kind}.md"))), lines)

    def test_no_picture_is_no_pass(self):
        self.assertEqual(gate.main([]), 2)
        self.assertEqual(gate.main(["not_there.png"]), 2)


if __name__ == "__main__":
    unittest.main()
