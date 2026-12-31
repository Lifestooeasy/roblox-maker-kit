# UI: screens for a Roblox game

How to make buttons, menus and pop-ups that work on a phone. Reading all of it takes about half an hour.

**Begin here:** `principles.md`, then `phone-first.md`. Use the rest when you build.

| File | What is in it |
|---|---|
| `principles.md` | One page of rules for what goes on a screen |
| `phone-first.md` | Screen sizes to test, notch and safe area, touch sizes, scaling |
| `components.md` | Recipes for buttons, tiles, bars, cards and pop-ups, with values |
| `screens.md` | Layouts for results, shop, leaderboard, missions, waiting; number formats |
| `buttons-that-answer.md` | A sign at every touch, phone faults we found, how to press every button by program |
| `same-on-every-page.md` | Why good pages can feel unfinished together, and rules against it |
| `juice.md` | Motion and feedback: timings and easing in a table |
| `styles.md` | Five looks to start from, described in words |
| [`looks/`](looks/README.md) | Twelve looks with pictures, colours and a Theme file; Pow! and Neon Night as code |
| `words.md` | What to write on buttons and hints |
| `checklist.md` | An audit you can run before you publish, with a script |
| `gotchas.md` | Roblox UI traps and their fixes |
| `html-to-roblox/` | A tool: draw a screen in HTML, get a Luau script that builds it |

Most numbers here are starting points, not laws. Where a number has no source next to it, it is our own judgement. Try it on a real phone.

## Where our notes disagreed, and what we chose

| Question | The other view | What this kit says |
|---|---|---|
| Text size | `TextScaled` on every label, the frame decides the size | Set `TextSize` yourself and scale the whole screen with one `UIScale`. `TextScaled` only for text of unknown length, with a size limit |
| Layout | Size everything in `Scale` | Sizes in points (`Offset`), places from the edges, one `UIScale` |
| Smallest button | 48 everywhere | 44 is the floor, 48 normal, 64 for the main one |
| Icons | Icon alone is fine in a side rail | A picture and one word |
| Smallest text | 12 | 14 for anything a player must read; never under 12 |
