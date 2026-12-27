# Style directions

Five looks to be inspired by. Pick **one**, write its colours and sizes into a `Theme` module, and keep it. These are descriptions, not copies of any game: make your own mascot, icons and pictures.

| Look | Mood | Panels | Buttons | Fonts | Good for | Watch out |
|---|---|---|---|---|---|---|
| **Building blocks** | Cheerful toy box | White, thick coloured outline, small soft shadow | Chunky, visible edge, sink when pressed | FredokaOne, Builder Sans | Young players, collecting | White words on light orange or green are hard to read: use dark words |
| **Candy sticker** | Loud vinyl stickers | Saturated colour, 4 to 6 point near-black outline, white gloss on top | Pill shaped, two-tone | LuckiestGuy or FredokaOne | Clickers, simulators | Two strong colours per area, never six |
| **Quiet dark** | Calm and modern | Dark grey, solid, one thin pale line | One strong accent, press by scale 0.96 | Montserrat Heavy, Builder Sans | Strategy, older players | Dark on dark goes flat; weak outdoors |
| **Lantern glass** | Warm evening | Plum glass, soft glow | Deep ember; only the "buy" button is gold | Montserrat Heavy, Builder Sans | Adventure, older players | Glows cost effort; keep them few |
| **Daylight** | Fresh, round, young | Blue panels, large corners, 2 to 3 point pale lines | Pink, gold and green with a 4 point lip | Builder Sans ExtraBold | Social and family games | Keep the background quieter than the buttons |

## Colour, whatever the look
- **Neutrals:** background, panel, raised panel, line, text, dim text.
- **One accent** for the main button and the selected tab.
- **Meaning:** green success, red danger, amber warning.
- **Money:** one colour for earned coins, another for Robux. Never reuse them as decoration.
- About 60 % neutral, 30 % second surface, 10 % accent.
- Check text against its background with a contrast checker: at least 4.5 to 1, or 3 to 1 for large text ([WCAG](https://www.w3.org/WAI/WCAG22/quickref/#contrast-minimum)).

## Text over the game world
Never put bare text on the world. Use a dark plate (about 10 % see-through), or a 2 to 3 point dark outline on the letters.

## Icons
One style only: either flat white shapes on coloured plates, or full colour with the same outline. Mixed sets look broken. Use pictures you made or that have a licence which allows it.

## The cheap way to a finished look
`UICorner`, `UIStroke` and `UIGradient` need no uploaded pictures and stay sharp on every screen. Use 9-slice images (`ScaleType = Slice`) only for bevels and ornate frames.
