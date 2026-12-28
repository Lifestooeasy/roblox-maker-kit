# Pow! as built

The comic look after it was built into a game: orange and violet on ink, bursts for the big news. **For:** Races, fights, heroes.

![Main screen](home.jpg)
![A window](card.jpg)

## Colours
| Role | Hex (top to bottom) |
|---|---|
| Ground behind a full page | `#3A1789` to `#FF8A3A` |
| Window | `#FFF4DE` to `#FFF4DE` |
| Line | `#1B0B33` |
| Text / quiet text / ink | `#1B0B33` / `#5A4A70` / `#1B0B33` |
| Main | `#7A3FF2` to `#7A3FF2` |
| Go, buy | `#FF7A1F` to `#FF7A1F` |
| Coins | `#FFC62B` to `#FFC62B` |
| Close, warning | `#D42A2A` to `#D42A2A` |
| Second | `#8D63E6` to `#8D63E6` |

As code: `tokens.luau`.

## Letters
**Bangers** for titles, buttons and numbers: in Roblox as `Enum.Font.Bangers`, elsewhere from [Google Fonts](https://fonts.google.com/specimen/Bangers), licence SIL OFL 1.1. Small text: Builder Sans (in Roblox).

## Shapes and shadows
Corner 3.5 (speech bubble 19), ink line 2.5 (chips 2, burst 5). Plates lean 2 degrees; pictures and words stand straight. Bursts have 12 points, inner radius 75%. Behind a card picture, 40 rays in two tones. Dots every 6, 3.5 wide, ink at 13%.
**Shadows:** Hard, ink, 3 right and 4 down, no blur: a second frame behind.

## Buttons
Flat plate, shine on the upper left third (white 33%, hard edge), white word with an ink line of 4 to 5. One orange button on a screen; violet second; pale violet for Back.

| State | What changes |
|---|---|
| Rest | as above |
| Finger down | plate and word move 3 right 4 down, shadow gone, 0.05 s |
| Let go | back with one swing from 1.06, 0.15 s |
| Not now | grey face, no shine, stays readable, and says why when tapped |
| New | red dot 16, or 23 with a number |
| Open tab | orange, 5 taller |

## Windows
Cards: rays above, dotted paper below. Pages: dots over a dark violet veil. Talk comes in speech bubbles.

## Do not
Capitals only, nothing under 13; numbers that matter at 14 or more (the 7 looks like a 1). Nothing blinks or spins where chances are shown. Do not mix it with a second look or a second icon style.

The pictures are the design drawings (browser), with stand-in pictures. The code: [../built](../built/README.md).
