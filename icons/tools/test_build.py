"""python3 -m unittest discover -s icons/tools"""
import shutil
import tempfile
import unittest
from pathlib import Path

from PIL import Image

import build


class Sheets(unittest.TestCase):
    def test_the_kit_fits_its_maps(self):
        self.assertEqual(build.check(), [])

    def test_a_changed_picture_is_found(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            shutil.copytree(build.ROOT / "png" / "toy", root / "png" / "toy")
            build.build(root)
            self.assertEqual(build.check(root), [])
            Image.new("RGBA", (256, 256)).save(root / "png" / "toy" / "book.png")
            self.assertEqual(build.check(root), ["toy/book: the cell is not the picture"])


if __name__ == "__main__":
    unittest.main()
