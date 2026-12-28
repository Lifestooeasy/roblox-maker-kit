# Candy Arcade

Bulbs, candy stripes and big round push buttons. **For:** Minigames, spinners, obbies.

![Main screen](home.jpg)
![A window](card.jpg)

## Colours
| Role | Hex (top to bottom) |
|---|---|
| Ground behind a full page | `#FF4FA0` to `#C91F78` |
| Window | `#FFFFFF` to `#FFE6F2` |
| Line | `#E6B3CF` |
| Text / quiet text / ink | `#4A1650` / `#A77FC4` / `#8E1254` |
| Main | `#2F8BF0` to `#0F52B5` |
| Go, buy | `#45D05F` to `#147A2E` |
| Coins | `#FFCF3A` to `#C67F00` |
| Close, warning | `#F2453D` to `#A3151D` |
| Second | `#C9A8E0` to `#8E6FB0` |

As code: `tokens.luau`.

## Letters
**Luckiest Guy** for titles, buttons and numbers: in Roblox as `Enum.Font.LuckiestGuy`, elsewhere from [Google Fonts](https://fonts.google.com/specimen/Luckiest+Guy), licence Apache 2.0. Small text: Builder Sans (in Roblox).

## Shapes and shadows
Circles and pills. A ring of light bulbs round the main button and the windows.
**Shadows:** A thick pink edge below the window, white and dark rings round it.

## Buttons
Round push button on a ring, word on a white pill. Moves down into the ring.

| State | What changes |
|---|---|
| Rest | as above |
| Finger down | moves down onto its edge, 0.08 s |
| Let go | back with one small swing, 0.18 s |
| Not now | grey face, no shine, stays readable, and says why when tapped |
| New | red dot at the top right |

## Windows
Pink machine front with bulbs, white inner panel, purple title bar.

## Do not
Blinking bulbs near text, or anything that flashes fast. Do not mix it with a second look or a second icon style.

The pictures are drawings in a browser, not screens of a running game; icons from [../../../icons](../../../icons/README.md) (`gloss`).
