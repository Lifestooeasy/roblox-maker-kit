# Performance: phones, detail levels, memory

Make your game run well on a cheap phone without making it ugly on a PC. The idea in one line: **the server sends facts, each device draws only what its player can see, at the detail that device can carry.**

## Where to begin
New here: read `budgets.md`, turn on streaming (`smart-loading.md`), then keep `checklist.md` open. Already slow: go straight to `measure.md`.

| File | What is in it |
|---|---|
| [budgets.md](budgets.md) | How much is too much: parts, triangles, draw calls, memory, textures, scripts |
| [low-and-high-poly.md](low-and-high-poly.md) | Which things get detail, how to make a far version, when to swap |
| [smart-loading.md](smart-loading.md) | Streaming or your own loader, making shapes, one thing a frame |
| [memory-and-leaks.md](memory-and-leaks.md) | Why a game gets slower the longer it runs, and the mends |
| [networking.md](networking.md) | What to send, how often, and the limits of remotes |
| [measure.md](measure.md) | Find the slow thing in 15 minutes |
| [checklist.md](checklist.md) | Tick before you publish |
| [code/](code/README.md) | A distance loader you can paste in: two levels, a budget, "simple graphics" |
| [tests/](tests/) | Tests for the loader, run with Lune |

"Measured" means we measured it in one of our own games, on the machine named there. "Rule of thumb" is a starting guess: measure your own game.

Roblox's own guide, which changes over time: https://create.roblox.com/docs/performance-optimization
