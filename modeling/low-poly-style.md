# Low-poly that looks good

Low-poly is a style, not a damaged high-poly mesh. It runs well on phones and hides what generators get wrong.

## Shape
- **Chunky.** Thick legs, big head, rounded forms. Thin parts (ropes, antennae, grass blades) break when decimated: make them separate parts or leave them out.
- **Silhouette first.** If the black outline says what it is, it works.
- **Big features.** Anything smaller than about a tenth of the model tends to vanish.

## Colour
- A few clear colour areas, each one solid. No noise, no painted shadows, no shine.
- One flat colour per triangle gives the faceted look and needs no texture (`tools/to_luau.py` does this).
- One palette for the whole game. Write the colours down and reuse them.
- Matte materials (SmartPlastic). Light and shadow come from the game, not from the texture.

## Budgets to start with
| Thing | Triangles |
|---|---|
| Main character or creature | 3,000 (6,000 for high graphics) |
| Prop | 800–3,000 |
| Far away | 300 |

Guesses that worked in our projects, not Roblox limits. Multiply by how many are on screen: 50 creatures × 3,000 = 150,000.

## One style across many models
- Write one style sentence and add it to **every** prompt.
- Same camera angle, same light, same background.
- For example (a pattern, not tried in this wording): "toy figure of soft plastic, big simple forms, every part in one plain colour, even light, white background".
- Put new models next to old ones before you accept them.

## Parts that must move
Keep legs, ears, tail and wings as **separate meshes** with the turning point at the joint. One fused mesh can only hop, lean and squash.
