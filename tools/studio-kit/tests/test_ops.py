"""Generate real execute_luau chunks with kit/luau_ops.py, then run them in Lune against fake Studio objects."""
import os, subprocess, sys, tempfile, unittest
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "kit"))
import luau_ops


class OpsInLune(unittest.TestCase):
    def test_ops(self):
        d = tempfile.mkdtemp()
        chunks = {
            "camera_front.luau": ("camera", {"target": "Workspace.House", "view": "front"}),
            "camera_three.luau": ("camera", {"target": "Workspace.House", "view": "threequarter", "padding": 0.1}),
            "camera_ortho.luau": ("camera", {"target": "Workspace.House", "view": "front", "ortho": True, "client": True}),
            "camera_missing.luau": ("camera", {"target": "Workspace.Nope"}),
            "probe_touch.luau": ("gui_probe", {"touch": True, "crop": "LocalPlayer.PlayerGui.Main.Menu.Title"}),
            "probe_nologs.luau": ("gui_probe", {"logs": False, "crop": "LocalPlayer.PlayerGui.Main.Menu.Title"}),
            "set_orientation.luau": ("set_orientation", {"orientation": "Portrait"}),
        }
        for name, (op, args) in chunks.items():
            with open(os.path.join(d, name), "w") as f:
                f.write(luau_ops.chunk(op, args))
        r = subprocess.run(["lune", "run", "tests/test_ops.luau", d], cwd=ROOT, capture_output=True, text=True)
        print(r.stdout[-3000:], r.stderr[-2000:])
        self.assertEqual(r.returncode, 0)


if __name__ == "__main__":
    unittest.main()
