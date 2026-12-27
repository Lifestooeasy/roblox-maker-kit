# From words to a low-poly Roblox mesh, on your own computer

Times were measured by us on a fast, recent Mac. A weaker computer takes much longer.

| # | Step | Tool | In → out | Check by number | Time |
|---|---|---|---|---|---|
| 1 | Reference picture | Z-Image-Turbo (8 steps, run with [mflux](https://github.com/filipstrand/mflux)) | words → one side view | look at it | ~30 s |
| 2 | Cut out | BiRefNet | picture → picture with transparent background | edges clean | ~5 s |
| 3 | 3D | Pixal3D, Metal build [pixal3d.cpp](https://github.com/raven38/pixal3d.cpp) | picture → dense textured mesh (up to about a million triangles) | it finished; leg and ear count | 5–10 min |
| 4 | Turn upright and forward | `tools/orient.py`, or by eye in Blender | mesh → mesh | front picture shows the face | seconds |
| 5 | Low-poly | `tools/decimate.py` (voxel 0.0025) | dense → 3,000 triangles | `check_mesh.py` passes | ~10 s |
| 6 | Colours back | `tools/bake.py` | low-poly + dense → textured GLB | | ~20 s |
| 7 | Quality | `check_mesh.py`, `compare_shapes.py`, `turntable.py` | GLB → numbers and four pictures | below | ~5 s |
| 8a | Into the game, no upload | `tools/to_luau.py` + `LoadMesh.luau` | GLB → Luau module | ≤ 20,000 triangles | < 1 s |
| 8b | Into the game, uploaded | Studio's 3D Importer | GLB → MeshPart | see `upload-rules.md` | minutes, plus moderation |

```
blender -b -P tools/decimate.py -- raw.glb low.ply 3000 0 0.0025
python tools/bake.py raw.glb low.ply model.glb
python tools/check_mesh.py model.glb
python tools/compare_shapes.py raw.glb model.glb
blender -b -P tools/turntable.py -- model.glb out/model
python tools/to_luau.py model.glb Fox Fox.luau --yaw 180
```

## The numbers
| Number | Good | Meaning if bad |
|---|---|---|
| `open_edges`, `winding_errors`, `edges_shared_by_3_or_more` | 0 | holes, or faces that will be invisible in Roblox |
| `tris` | at or under your budget | too heavy |
| `silhouette_iou_min` | ≥ 0.85 | a part is lost from some side |
| `raw_to_lp_p99` / `lp_to_raw_p99` | ≤ 0.02 | missing shape / extra webs and spikes |
| `volume_ratio` | 0.85–1.15 (only counts if the two above also moved) | bloated or shrunk |

Numbers first, pictures second. A picture tells you "something is off"; a number tells you whether your fix worked. Feed each check one deliberately broken input to prove it can fail.

## Step 1: what to ask the picture model for
Ask for: side profile facing left, chunky toy figure, smooth rounded forms, thick legs, no thin parts, plain light background, centred, no text, no base, no shadow. Name the animal exactly.

## Step 3: what we learned
- For animals, **one side view** worked best. Giving a mirrored copy as the second side put far legs and ears in the wrong place: a pig with six legs.
- A second view made by an image editor is not reliable. It sometimes returns the other side instead of the front. Check before you use it.
- Run **one GPU job at a time**. A second job in parallel made each 3D step six times slower. Closing or hiding Studio also helped (32 s to 17 s per step).
- Thin, busy shapes (legs) were faster than round full ones (trees, rocks): about 2–3 times.

## Step 4: turning
Generators do not agree on which way is up. Compare the outline of the mesh, turned in all 24 right-angle ways, with the outline of your input picture, and accept only a clear winner. Round or symmetric things tie: look at those yourself.

## Step 5: what breaks low-poly meshes
- Generated meshes are often many touching shells. "Clean-up" filters that delete small parts or bad faces tore out walls and windows before decimation even began. Decimate first; delete only what is clearly debris.
- Voxel remesh first gives one closed shell. Too coarse a voxel loses shape (0.004 did; 0.0025 worked).
- Thin walls and hollow buildings can crumble when voxelised. Use voxel size 0 for them and check.
- **More triangles matters more than a better method.** At 3,000 an elephant's trunk melted into its face; at 6,000 it was a trunk again.
