# Postcards

Stamps, airmail edges, a card from every place. **For:** Travel, exploring, worlds to unlock.

![Main screen](home.jpg)
![A window](card.jpg)

## Colours
| Role | Hex (top to bottom) |
|---|---|
| Ground behind a full page | `#38B0FF` to `#9FC4EF` |
| Window | `#FFF8E8` to `#FFE9C0` |
| Line | `#C9B88F` |
| Text / quiet text / ink | `#2C2350` / `#8A7C68` / `#0B3A8A` |
| Main | `#2585F5` to `#0B3A8A` |
| Go, buy | `#35B85A` to `#176B33` |
| Coins | `#FFC21F` to `#C27D05` |
| Close, warning | `#E8483F` to `#C22F35` |
| Second | `#9FB2D8` to `#6C80AC` |

As code: `tokens.luau`.

## Letters
**Fredoka One** for titles, buttons and numbers: in Roblox as `Enum.Font.FredokaOne`, elsewhere from [Google Fonts](https://fonts.google.com/specimen/Fredoka+One), licence SIL OFL 1.1. Small text: Builder Sans (in Roblox).

## Shapes and shadows
Stamps with a scalloped edge, airmail stripes (red, white, blue) round windows, round postmarks.
**Shadows:** One soft shadow, far down under windows.

## Buttons
A stamp: scalloped white edge, coloured field, word at the foot.

| State | What changes |
|---|---|
| Rest | as above |
| Finger down | moves down onto its edge, 0.08 s |
| Let go | back with one small swing, 0.18 s |
| Not now | grey face, no shine, stays readable, and says why when tapped |
| New | red dot at the top right |

## Windows
A postcard in landscape: picture left, facts right, airmail border.

## Do not
Scalloped edges drawn smaller than 3 pt: they turn to fuzz on a phone. Do not mix it with a second look or a second icon style.

The pictures are drawings in a browser, not screens of a running game; icons from [../../../icons](../../../icons/README.md) (`gloss`).
