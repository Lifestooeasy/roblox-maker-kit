# Buildings in code: twelve examples, three sizes each

Houses, shops, nature and one large landmark, drawn triangle by triangle into one mesh each with the pen of [shapes](../shapes/README.md). Nothing uploaded. That folder explains the pen and its limits; this one shows how to draw **a thing that is seen from near and from far**.

| File | What it is |
|---|---|
| `src/Catalogue.luau` | cottage, townhouse, flats, bakery, ice cream stall, book shop, oak, pine, rock, flower bed, fountain, clock tower |
| `src/Sizes.luau` | Which of the three sizes to show |
| `src/Grow.luau` | The small show when something is built: squat, spring, settle |
| `src/Site.luau` | The larger show: posts, planks and dust, then the house comes up out of the ground and its lights go on |
| `example.client.luau` | All twelve in a row in the starter place |
| `buildings.spec.luau` | The tests: `lune run tests/run buildings` from `code/` |

## Drawing in three sizes
1. **Draw the far one first:** the outline that tells it apart, in a few boxes. A tower is a shaft, a head and a point.
2. **Middle:** what is seen from across the street: the door, the sign, the chimney, the thing on the roof.
3. **Near:** windows, frames, stripes, small things.
4. Write it as one function with `if level >= 2`, so the three cannot drift apart. The test asks that all three stand on the ground and have about the same height.
5. **One sign says what it is:** a loaf on the bakery, a cone on the ice cream stall.
6. Fronts face -Z, the foot is at height 0. Then placing and turning is the same for all.

## Growing
`Grow.pose(t)` gives height and width factors. Exchange the old mesh for the new while it squats (`swap`), so the eye sees one thing grow. It is a function of the time alone: to skip it, pass `Grow.LONG`.

For something new on an empty lot there is `Site.play` (about 2 seconds). It asks `alive()` in every frame: a player may take the house away again while it rises. Do not use it for every small thing; what happens often has to be short.

## Traps
- **A LocalScript** (the pen works on the device). Everything under "When not to use it" in [shapes](../shapes/README.md) holds here too.
- Set `Parent` only when it changes in a real game; the example is short rather than careful. Check a few buildings each frame, not all.
- Bake one mesh for each name and size and `:Clone()` it for every further lot.
- Faces that lie exactly on each other flicker. Put a door or a window a little proud of its wall.
- Tested in a terminal (the facets are counted and measured). **Not looked at in Studio in this form**: expect to nudge some numbers.
