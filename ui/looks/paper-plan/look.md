# Paper Plan

Blueprints that fold up into paper models. **For:** Crafting, puzzles, building from plans.

![Main screen](home.jpg)
![A window](card.jpg)

## Colours
| Role | Hex (top to bottom) |
|---|---|
| Ground behind a full page | `#1F66DD` to `#1A56C4` |
| Window | `#2A78F0` to `#1A56C4` |
| Line | `#FFFFFF` |
| Text / quiet text / ink | `#FFFFFF` / `#B9CDF5` / `#0B3A8A` |
| Main | `#2A78F0` to `#17408F` |
| Go, buy | `#35B85A` to `#176B33` |
| Coins | `#FFC928` to `#C98A06` |
| Close, warning | `#F5525B` to `#B5143A` |
| Second | `#FFFFFF` to `#D5E2FA` |

As code: `tokens.luau`.

## Letters
**Patrick Hand** for titles, buttons and numbers: in Roblox as `Enum.Font.PatrickHand`, elsewhere from [Google Fonts](https://fonts.google.com/specimen/Patrick+Hand), licence SIL OFL 1.1. Small text: Builder Sans (in Roblox).

## Shapes and shadows
Small corners, one folded corner on buttons, a grid and measuring lines on windows, dashed frames for empty places.
**Shadows:** Small and soft, paper on a table.

## Buttons
Flat paper in one colour with its top right corner folded down.

| State | What changes |
|---|---|
| Rest | as above |
| Finger down | moves down onto its edge, 0.08 s |
| Let go | back with one small swing, 0.18 s |
| Not now | grey face, no shine, stays readable, and says why when tapped |
| New | red dot at the top right |

## Windows
Blue blueprint with a white grid and a double white frame; buttons are white paper.

## Do not
Thin hand letters under 15 pt. Grid lines as strong as the text. Do not mix it with a second look or a second icon style.

The pictures are drawings in a browser, not screens of a running game; icons from [../../../icons](../../../icons/README.md) (`gloss`).
