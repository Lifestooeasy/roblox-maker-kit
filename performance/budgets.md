# Budgets

A budget is a number you agree not to pass. It stops a game from getting slow one small addition at a time.

Roblox aims for 60 frames a second: **16.7 ms** for everything in one frame ([source](https://create.roblox.com/docs/performance-optimization/identify)). A cheap phone that holds 30 (33 ms) is still playable (rule of thumb).

## The table
What is in view or running at once. Start here, then measure.

| | Cheap phone | Normal phone | PC | Source |
|---|---|---|---|---|
| Triangles in view | 200,000 | 500,000 | 1,000,000 | PC: Roblox's example. Phones: rule of thumb |
| Draw calls | 300 | 500 | 1,000 | PC: Roblox's example. Phones: rule of thumb |
| Parts and MeshParts near the player | 5,000 | 10,000 | 20,000 | rule of thumb |
| Client memory, whole game | under 800 MB | under 1.2 GB | under 2 GB | rule of thumb |
| Your scripts, per frame | 2 ms | 3 ms | 4 ms | rule of thumb |
| Building work spread per frame | 3 to 7 ms | 5 to 7 ms | 7 ms | Roblox suggests about 5 ms; we use 7 ms in one of our games |
| Lights with shadows | 0 | a few | more | rule of thumb |
| Particle emitters running | 10 | 20 | 50 | rule of thumb |

- Roblox's example figures are "below 1,000 draw calls and 1,000,000 triangles" on **your** baseline device, and it warns against designing around exact numbers ([source](https://create.roblox.com/docs/performance-optimization/design)). A developer's forum suggestion is half of that: [post](https://devforum.roblox.com/t/real-world-building-and-scripting-optimization-for-roblox/3127146).
- Pick one real cheap phone as your baseline. Studio's device emulator changes the screen size, not the speed (measured).

## Hard limits
| Thing | Limit | Source |
|---|---|---|
| One mesh | 20,000 triangles | [mesh specifications](https://create.roblox.com/docs/art/modeling/specifications) |
| One EditableMesh | 60,000 vertices, 20,000 triangles | [EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh) |
| Editable meshes alive at once on a client | a tight memory budget set by the device; about 8 in practice | [docs](https://create.roblox.com/docs/reference/engine/classes/AssetService) (budget); 8 is measured and reported by developers |
| Server memory | 6.25 GiB + 100 MiB × most players connected; stay under half | [source](https://create.roblox.com/docs/performance-optimization/identify) |

## Textures
Memory depends on the number of pixels, not on the file size ([source](https://create.roblox.com/docs/performance-optimization/improve)).

| Object size | Texture |
|---|---|
| about 5 × 5 studs | 256 × 256 |
| about 10 × 10 studs | 512 × 512 |
| about 20 × 20 studs | 1024 × 1024 |

Source: [texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications). Roblox says most images need at most 512 × 512, and small ones under 256 × 256. A flat colour costs nothing: a low-poly style with coloured parts needs few textures.

## One example from a real scene (measured)
A hub with 1,528 placed MeshParts (116,000 triangles) plus about 55 animated creatures (150,000 to 180,000 triangles). On a fast laptop, adding 587,000 more triangles did not move GPU time beyond the noise. The real costs were **scripts**: posing creatures every frame, and one big calculation at join. This says nothing about a phone's GPU. It does say: measure before you cut models.
