# Neon Night

Glowing signs over dark glass, at night. **For:** Night towns, music, older players.

![Main screen](home.jpg)
![A window](card.jpg)

## Colours
| Role | Hex (top to bottom) |
|---|---|
| Ground behind a full page | `#1A1046` to `#0E0828` |
| Window | `#2A1A6E` to `#160C3C` |
| Line | `#6EC3FF` |
| Text / quiet text / ink | `#FFFFFF` / `#B8AEE8` / `#0E0828` |
| Main | `#3FA6FF` to `#1F6FD0` |
| Go, buy | `#35D65F` to `#137A2A` |
| Coins | `#FFB91F` to `#B86A00` |
| Close, warning | `#FF4D6A` to `#B5143A` |
| Second | `#8A6CFF` to `#4A34A8` |

As code: `tokens.luau`.

## Letters
**Fredoka One** for titles, buttons and numbers: in Roblox as `Enum.Font.FredokaOne`, elsewhere from [Google Fonts](https://fonts.google.com/specimen/Fredoka+One), licence SIL OFL 1.1. Small text: Builder Sans (in Roblox).

## Shapes and shadows
A dark board with a bright tube a little inside its edge. Each place in the menu has its own tube colour.
**Shadows:** No drop shadow: the tube lights the board and, round windows, the world.

## Buttons
Dark face, coloured tube, white word. The main action is a filled, lit green or red.

| State | What changes |
|---|---|
| Rest | as above |
| Finger down | moves down onto its edge, 0.08 s |
| Let go | back with one small swing, 0.18 s |
| Not now | grey face, no shine, stays readable, and says why when tapped |
| New | red dot at the top right |

## Windows
Deep violet glass with an ice-blue tube, white title.

## Do not
Glow on every small thing. Thin coloured text on dark. A bright daytime world behind it. Do not mix it with a second look or a second icon style.

The pictures are drawings in a browser, not screens of a running game; icons from [../../../icons](../../../icons/README.md) (`gloss`).

Built in Luau: [neon-night, as built](../neon-night-built/look.md).
