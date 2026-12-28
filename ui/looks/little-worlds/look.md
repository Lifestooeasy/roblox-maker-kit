# Little Worlds

Every button is a tiny plot of land with its own sky. **For:** Building, farming, islands.

![Main screen](home.jpg)
![A window](card.jpg)

## Colours
| Role | Hex (top to bottom) |
|---|---|
| Ground behind a full page | `#59C2FF` to `#C5EFFF` |
| Window | `#FFFFFF` to `#F6FBFF` |
| Line | `#BCD3E6` |
| Text / quiet text / ink | `#20364A` / `#6F8AA0` / `#0D4D86` |
| Main | `#2585F5` to `#0D4D86` |
| Go, buy | `#4FCB63` to `#15803A` |
| Coins | `#FFC928` to `#C98A06` |
| Close, warning | `#F5525B` to `#A3151D` |
| Second | `#A9D3EC` to `#7FA8C4` |

As code: `tokens.luau`.

## Letters
**Fredoka One** for titles, buttons and numbers: in Roblox as `Enum.Font.FredokaOne`, elsewhere from [Google Fonts](https://fonts.google.com/specimen/Fredoka+One), licence SIL OFL 1.1. Small text: Builder Sans (in Roblox).

## Shapes and shadows
Discs and pills. Words sit on white labels below a round plot. Card tops are sky and grass.
**Shadows:** Light blue edge 6 pt below and a wide soft shadow.

## Buttons
A round base with a white rim, the picture standing on it and reaching above, word on a white label.

| State | What changes |
|---|---|
| Rest | as above |
| Finger down | moves down onto its edge, 0.08 s |
| Let go | back with one small swing, 0.18 s |
| Not now | grey face, no shine, stays readable, and says why when tapped |
| New | red dot at the top right |

## Windows
White thick frame, sky fading into the page, title in white with a blue shade.

## Do not
Pictures that are flat: the look needs things that seem to stand on the plot. Do not mix it with a second look or a second icon style.

The pictures are drawings in a browser, not screens of a running game; icons from [../../../icons](../../../icons/README.md) (`gloss`).
