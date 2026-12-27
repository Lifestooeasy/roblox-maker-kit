# Low and high poly

"Poly" means the triangles a model is made of. A **level of detail** (LOD) is a simpler copy shown when the thing is far away. The player should not see the difference.

## Which things get what
| Thing | Levels | Why |
|---|---|---|
| Held item, own character, what you stare at | 1 good one | always close |
| Creatures and characters that are many | full, then slower animation, then hidden | the animation often costs more than the triangles |
| Buildings, landmarks | full, far | seen from everywhere |
| Trees, rocks, fences (many copies) | full, mid, far or none | small savings times hundreds |
| Small clutter: flowers, pebbles | full, then none | nobody misses it |
| Floor, bridges, walls a player can touch | 1 | must never vanish or change shape |

## Let Roblox do it first
| Tool | What it does | Needs |
|---|---|---|
| `MeshPart.RenderFidelity = Automatic` (default) | highest detail under 250 studs, medium to 500, lowest beyond ([source](https://create.roblox.com/docs/parts/meshes)) | uploaded meshes |
| `Model.LevelOfDetail = StreamingMesh` (the older way; try SLIM first) | a coarse one-colour stand-in once the model is streamed out ([source](https://create.roblox.com/docs/reference/engine/classes/Model)) | streaming on |
| [SLIM](https://create.roblox.com/docs/workspace/streaming/slim) | builds lighter versions in the cloud and merges draw calls | streaming on, saved to Roblox, Team Create; anchored, unchanging models; no Humanoid, no particles |

Meshes that your script builds at run time (EditableMesh) get none of this as far as we know. Make their far versions yourself.

## How to make a far version
1. **Keep the outline and the colour.** That is all the eye gets from far away.
2. Drop, in this order: inner detail, small parts, lights, particles, sounds, animation, collisions, shadows.
3. Use a few large plain parts: a house is a box and a roof, a tree is a stick and a ball.
4. Give it its own part budget. For example: a whole player's base seen from next door at most 50 plain parts, and all far bases together under 400 (a guess to start from, not a tested maximum).
5. Keep it on the same spot, with the same size and main colour as the full one.
6. Name tags and signs may stay: they carry meaning.

## When to swap
How tall a thing looks on screen, in points (with the default camera, field of view 70):

`height on screen ≈ size in studs × screen height ÷ (1.4 × distance)`

Rule of thumb: full above about 40 points tall, mid from 40 to 15, far below 15.

**Swap without a jump:**
- **Two distances, not one.** Go far at 90 studs, come back at 80. Without this gap a player on the border sees flicker.
- **New first, then remove the old**, in the same frame.
- **Never swap what the player stands on.** Keep the floor separate from the looks.
- Big arrivals may rise or fade in over 1 to 2 seconds, so they look meant.
- Look again every 0.2 to 0.25 seconds. Every frame is waste.

## Example: one tree, three levels
A 12-stud tree built from triangles. A ball made by splitting a 20-face shape has 20, 80 or 320 triangles.

| Level | Built from | Triangles | Shown (phone, 375 points tall) |
|---|---|---|---|
| Full | trunk with 8 sides (16) + three crowns of 320 | 976 | under 80 studs |
| Mid | trunk with 6 sides (12) + one crown of 80 | 92 | 80 to 220 studs |
| Far | trunk with 4 sides (8) + one crown of 20 | 28 | beyond 220 studs |

200 trees, with 20 near, 60 middle and 120 far:
`20 × 976 + 60 × 92 + 120 × 28 = 28,400` triangles, against `195,200` if all were full. These are sums, not a frame-time measurement. On a screen twice as tall, double the distances.

## Creatures: the cheap wins (measured)
Settings that cut all client script time from 0.53 to 0.38 ms a frame in a scene with about 55 creatures (fast laptop, phone screen size):

| Rule | Value |
|---|---|
| Not drawn beyond | 120 studs (a small creature is about 6 points tall there) |
| Gap before it flips back | 10 studs |
| Animated every frame within | 45 studs |
| Animated beyond that | 20 times a second |
| Most other creatures drawn at once | 24, nearest first; your own are never dropped |

Trap: a hidden model (`Parent = nil`) is missed by code that walks the folder's children. Keep your own list of all models, or a model changed while hidden comes back wrong.
