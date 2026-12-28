# The two looks as Luau

The parts of **Pow!** and **Neon Night**, to copy into a game. Made from Roblox's own objects and fonts: nothing to upload.

## Try it
```
rojo build ui/looks/built -o looks.rbxlx
```
Open `looks.rbxlx` in Studio and press Play: Pow! on the left, Neon Night on the right. The place is the floor and spawn of the [starter place](../../../code/starter-place/README.md). To add it to your own game, copy `src` into ReplicatedStorage as a folder `looks`.

## Spec
| Part | Pow! | Neon Night |
|---|---|---|
| plate / glowing frame | `Pow.plate`: shine, hard ink shadow, leans 2 degrees | `Neon.frame`: board, tube, heart; `halo` for windows |
| button | `Pow.button`, can be off | `Neon.button`, can be off |
| tile with badge | `Pow.tile` | use `Neon.button` |
| tab | `Pow.tab` | `Neon.tab` |
| bar | `Pow.bar` | `Neon.bar` |
| star, bubble, card | `Pow.star`, `Pow.bubble`, `Pow.card` | use `Neon.frame` with `board = "card"` |

Each call returns the frame and a small table of things to change (`set.text`, `set.off`, `set.open`, `set.to`, `set.badge`). The comment at the top of each module lists the options.

**Rules the code keeps:** sizes in points for a 667x375 phone; a button that is off still answers a tap; one orange button on a Pow! screen; halo only on large things.

**Not in it:** halftone dots, rays behind cards and slanted (not turned) panels need uploaded pictures. Scaling for larger screens: put one `UIScale` on your ScreenGui, or see [ui-kit](../../../code/ui-kit/README.md). Strokes do not grow with a `UIScale`: multiply their thickness too.

## Files
- `src/Pow.luau`, `src/Neon.luau`: the parts. Begin with the comment at the top.
- `src/Base.luau`: making objects, words, a press.
- `example.luau`: one screen with all parts. `default.project.json`: the place it opens in.
- `built.spec.luau`, `test.luau`: `lune run ui/looks/built/test`.

**Checked:** the spec (outside Studio, with the kit's stand-in for Roblox), the type check and the build of the place. It has not been looked at in Studio.
