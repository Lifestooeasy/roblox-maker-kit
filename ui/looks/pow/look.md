# Pow!

A comic page: ink lines, halftone dots, slanted panels, bursts. **For:** Fights, heroes, races.

![Main screen](home.jpg)
![A window](card.jpg)

## Colours
| Role | Hex (top to bottom) |
|---|---|
| Ground behind a full page | `#FFE14A` to `#FFB52A` |
| Window | `#FFF36B` to `#FFD21F` |
| Line | `#17122E` |
| Text / quiet text / ink | `#17122E` / `#5A5070` / `#17122E` |
| Main | `#2585F5` to `#0E4FA8` |
| Go, buy | `#2FC257` to `#0B5A26` |
| Coins | `#FF8A1C` to `#C25A00` |
| Close, warning | `#F2453D` to `#A3151D` |
| Second | `#9A63FA` to `#5C2FB8` |

As code: `tokens.luau`.

## Letters
**Bangers** for titles, buttons and numbers: in Roblox as `Enum.Font.Bangers`, elsewhere from [Google Fonts](https://fonts.google.com/specimen/Bangers), licence SIL OFL 1.1. Small text: Builder Sans (in Roblox).

## Shapes and shadows
Nearly square corners, thick ink outline everywhere, plates lean a few degrees, the main button is a jagged star.
**Shadows:** Hard ink shadow to the lower right, no blur.

## Buttons
Flat colour with dots, ink outline, white capitals outlined in ink. Jumps onto its shadow when pressed.

| State | What changes |
|---|---|
| Rest | as above |
| Finger down | moves down onto its edge, 0.08 s |
| Let go | back with one small swing, 0.18 s |
| Not now | grey face, no shine, stays readable, and says why when tapped |
| New | red dot at the top right |

## Windows
Yellow dotted panel, ink frame, title bar in blue with rays behind the picture.

## Do not
Small letters (Bangers has none). Blur. Thin lines. Do not mix it with a second look or a second icon style.

The pictures are drawings in a browser, not screens of a running game; icons from [../../../icons](../../../icons/README.md) (`gloss`).

Built in Luau: [pow, as built](../pow-built/look.md).
