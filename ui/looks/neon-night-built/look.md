# Neon Night as built

The night look after it was built into a game: one plate with a lit tube, used for everything. **For:** Night towns, music, older players.

![The tubes and boards](home.jpg)
![A window](card.jpg)

## Colours
| Role | Hex (top to bottom) |
|---|---|
| Ground behind a full page | `#1A1046` to `#0E0828` |
| Window | `#22166F` to `#100838` |
| Line | `#6F9BFF` |
| Text / quiet text / ink | `#FFFFFF` / `#B8AEE8` / `#0E0828` |
| Main | `#1F7DFF` to `#0E3F99` |
| Go, buy | `#21BD5C` to `#08762F` |
| Coins | `#FFC93D` to `#FFA000` |
| Close, warning | `#FF4A5C` to `#C40F2C` |
| Second | `#33259A` to `#1F1568` |

As code: `tokens.luau`.

## Letters
**Fredoka One** for titles, buttons and numbers: in Roblox as `Enum.Font.FredokaOne`, elsewhere from [Google Fonts](https://fonts.google.com/specimen/Fredoka+One), licence SIL OFL 1.1. Small text: Builder Sans (in Roblox).

## Shapes and shadows
One plate for all: a dark board, a bright tube 3 pt thick a little inside its edge (2 pt dark rim outside it), a light heart 1 pt in the tube. Corners 14, windows more. Unlit plates (cannot pay, locked) have a dull tube.
**Shadows:** None. The tube lights its own board; only windows also light what is round them.

## Buttons
Text white with a 2 pt ink line. Tube colour says the place (red shop, blue friends, teal map, gold gift). Lit green: buy and go on. Red: close. Violet: costs Robux.

| State | What changes |
|---|---|
| Rest | as above |
| Finger down | shrinks to 0.96, 0.08 s |
| Let go | back to 1, 0.08 s |
| Not now | dark green board, word a third see-through, says why when tapped |
| New | red dot at the top right |

## Windows
Night blue board, ice blue tube, light round it. Tabs: the open one is lit and has a white tube.

## Do not
The five text sizes 34, 24, 18, 15, 13 and no others. Do not mix it with a second look or a second icon style.

The pictures show the parts, drawn from the numbers in a browser; they are not screens of a game. The code: [../built](../built/README.md).
