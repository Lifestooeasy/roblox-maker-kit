# Getting a mesh into Studio: the right way up, the right size

What goes wrong most often: the model lies on its side, looks backwards, is as big as a house, or is too heavy. Fix all four **before** you place it a hundred times.

## The frame to aim for
| Thing | Want | Why |
|---|---|---|
| Up | +Y | Roblox's up |
| Front | −Z | a part's `LookVector` points to −Z, so code that turns it towards something works ([CFrame](https://create.roblox.com/docs/workspace/cframes)) |
| Origin | centred, feet at 0 | placing on the ground is then simple |
| Size | in studs | measure against a default character, about 5 studs tall |
| Triangles | ≤ 20,000 per mesh; far less for things you copy often | see `upload-rules.md` and `low-poly-style.md` |

## Before import: `tools/orient.py`
```
# you know how the file lies
python tools/orient.py model.glb ready.glb --up +z --front -y --height 4
# you have the picture it was made from, and want the turn found
python tools/orient.py model.glb ready.glb --match side.png --view left --height 4
python tools/check_mesh.py ready.glb
```
`--match` tries all 24 right-angle turns and takes the one whose outline fits the picture. It refuses when two turns fit about equally (balls, barrels, a front view of something whose front and back look alike). Then look yourself. **Tried on made-up box shapes only, not on a real generated model.**

Do not guess "which way is up" from the file type: formats and generators disagree (`.glb` is Y-up, Blender works Z-up).

## Import
1. In Studio: **File → Import**, pick the file.
2. In the preview, check **Scale Unit** (default Studs), **World Forward** (default Front) and **World Up** (default Top), and read the size and triangle count shown.
3. Turn **Upload to Roblox** off while you only try things; on when it is right. Uploading is moderated: see the check in `upload-rules.md` first.
4. Tick **Anchored** for scenery (it is off by default).

Steps and defaults are from Roblox's [3D Importer page](https://create.roblox.com/docs/studio/importer), read December 2026. We did **not** try whether a `.glb` made by `orient.py` arrives facing forward with the default settings. So:

## After import: `tools/CheckImported.luau`
Select the model, paste the script into the Command Bar. It prints size, anchoring, collision and texture, and puts a red ball where the front is. If the face looks away from the ball, run `orient.py` again with `--yaw 180` (or 90, −90) and import again. Set `TARGET_HEIGHT` in the script to resize. **Compiled, not yet tried in Studio.**

## Without an upload
`tools/to_luau.py` turns the mesh into a Luau module and `tools/LoadMesh.luau` builds it in the game (limits in `upload-rules.md`). It already uses the frame above; turn with `--yaw`.

## Keep a record
For each model keep the final numbers in one table: name, width, height, depth, triangles, how it was turned, asset id, licence. When a model looks wrong later, you know whether the file or your code did it.
