# Upload rules

Roblox changes limits. The links are the truth; numbers here were read in December 2026.

## Limits
| What | Limit | Source |
|---|---|---|
| Triangles in one mesh | 20,000 | [modeling specifications](https://create.roblox.com/docs/art/modeling/specifications) |
| Bones that move one vertex | 4 | same |
| Animation tracks in one model file | 1 | same |
| Editable mesh | 20,000 triangles, 60,000 vertices | [EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh) |
| Texture | up to 4096×4096; UV texture maps capped at 1024×1024 | [texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications) |
| Upload through Open Cloud | one asset per call, file up to 20 MB | [assets guide](https://create.roblox.com/docs/cloud/guides/usage-assets) |
| Avatar items | own, smaller budgets | linked from the specifications page |

Formats for the [3D Importer](https://create.roblox.com/docs/studio/importer): `.fbx`, `.gltf`/`.glb`, `.obj` (`.obj` carries less). For FBX settings from Blender see [export requirements](https://create.roblox.com/docs/art/modeling/export-requirements).

Meshes need closed surfaces with no holes or backfaces showing. Uploaded assets start private to you; upload to the group that owns the game if a group owns it ([assets](https://create.roblox.com/docs/projects/assets)).

## Collision
Set [`CollisionFidelity`](https://create.roblox.com/docs/workspace/collisions) on every MeshPart:

| Setting | Use for |
|---|---|
| `Box` | small things, things nobody touches |
| `Hull` | solid lumps: rocks, crates |
| `Default` | shapes with hollows you can walk into |
| `PreciseConvexDecomposition` | rarely; most expensive |

For decoration also turn off `CanCollide`, `CanTouch` and `CanQuery`. For animals: one simple invisible box for collision, the meshes without it.

## Naming
`thing_variant_part`, for example `fox_red_legFL`. Plain letters, no spaces, no brand or character names. Keep a list: file, asset id, source, licence, date. An id alone tells nobody anything later.

## Check before every upload
Moderation strikes hit the whole account, not only the one picture. Never upload a batch you have not looked at.

- [ ] `check_mesh.py` passes
- [ ] Seen from four sides (`turntable.py`), **including from below and behind**: shapes can hide things that look wrong
- [ ] No text, logo, brand, or lookalike of a known character
- [ ] Nothing rude or bloody in shape or texture
- [ ] You know the licence of everything that went into it
- [ ] The name is not someone's trademark
- [ ] Upload a few, wait for moderation, then continue

If an AI model does the looking: give it a numbered list of things that must be true, make "cannot tell" count as fail, and first show it one bad example to prove it says no.

Luau mesh modules (`to_luau.py`) need no upload. That does not free them from Roblox's rules: players still see them.
