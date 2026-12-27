# Modeling

How to get 3D things into a Roblox game, small in triangles and safe to upload. **Start with `ways-to-get-models.md`.**

| File | What it is |
|---|---|
| `ways-to-get-models.md` | Shapes in code, generated meshes, Studio's generators, buying: which when, cost, licence |
| `pipeline.md` | A local chain from words to a low-poly Roblox mesh, step by step, with the checks |
| `into-studio.md` | Right way up, right size, right triangle count, and the import clicks |
| `fixing-broken-meshes.md` | Holes and missing walls in generated meshes |
| `low-poly-style.md` | How to make cheap meshes that look good |
| `upload-rules.md` | Limits, collision, naming, and the check before an upload |
| `tools/check_mesh.py` | Triangle count, holes, turned faces. Pass or fail |
| `tools/decimate.py` | Dense mesh to low-poly (runs inside Blender) |
| `tools/bake.py` | New UVs and the old colours on the low-poly |
| `tools/compare_shapes.py` | Did the low-poly keep the shape? |
| `tools/turntable.py` | Four pictures of a mesh (runs inside Blender) |
| `tools/to_luau.py` | Mesh to a Luau data module, no upload |
| `tools/orient.py` | Turn upright and forward, set the height |
| `tools/LoadMesh.luau` | Builds a MeshPart from that module in the game |
| `tools/CheckImported.luau` | Size, settings and front of a model in Studio |

Moving the things you made: `../animation/`.

## Set up the tools
```
python3 -m venv .venv && . .venv/bin/activate
pip install numpy trimesh scipy networkx pillow xatlas
python tools/check_mesh.py --selftest
```
Blender 4.2 or newer for `decimate.py` and `turntable.py`. The Python and Blender tools were run on macOS on a test sphere. `LoadMesh.luau` was only compiled, **not yet tried in Studio**.
