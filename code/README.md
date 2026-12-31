# Code: bricks for a first game

Small pieces that work together, each in a folder of its own, each with a test. MIT licence: copy them, also into a game that earns money.

**Begin with [starter-place](starter-place/README.md).** In ten steps it takes you from an empty computer to a game that runs in Studio, and it already uses three of the bricks.

| Folder | What it is for |
|---|---|
| [starter-place](starter-place/README.md) | the game you copy and change |
| [ui-kit](ui-kit/README.md) | screens, buttons, counters, pop-ups for every device |
| [saves](saves/README.md) | keeps what players have |
| [live-numbers](live-numbers/README.md) | change prices and switches while the game runs |
| [game-basics](game-basics/README.md) | what every game needs: leaderstats, settings, calls, Robux, rewards, top 10, messages, sound, start and end |
| [asking](asking/README.md) | requests to the server: limits, giving up, a button that answers at once, where players are stuck |
| [small-faults](small-faults/README.md) | the black field at the thumbstick, screens lost after a fall, rounds that start too early, noise |
| [languages](languages/README.md) | the player's own language while the game runs |
| [funnel](funnel/README.md) | where new players stop |
| [random-draws](random-draws/README.md) | boxes with honest chances |
| [shapes](shapes/README.md) | low-poly trees and houses made by a script |
| [crowds](crowds/README.md) | many moving figures at once: they sit, think and react |
| [grab](grab/README.md) | pick somebody up, carry, throw |
| [rides](rides/README.md) | a bus or platform that moves, and who is aboard |
| [placing](placing/README.md) | build mode: put down, turn, click wall to wall, undo, camera |
| [streets](streets/README.md) | a net of streets with round corners, or a ring, and cars that give way |
| [buildings](buildings/README.md) | twelve buildings and things in code, three sizes each |
| [reveal](reveal/README.md) | a cube that opens and lets something out |
| [tour](tour/README.md) | a guide who shows a new player the way, and never forces |
| [tests](tests/README.md) | a stand-in for Roblox: play the game in a terminal |

| File | What it is |
|---|---|
| `check.sh` | runs all tests, examples, type checks and builds |
| `rokit.toml` | the tools and their versions, for `rokit install` |

## Is everything still fine?

```
bash check.sh            # all, one line for each
bash check.sh saves      # only what has this word in its name
```

It needs the tools (`rokit install`), and the internet the first time: it fetches the list of Roblox's own types. On Windows run it in Git Bash. When a line says `FAIL`, open the file it names.

## How the bricks are made
- Each one stands alone. Take `src`, leave the rest.
- Sums and rules are apart from Roblox, so a terminal can test them.
- The first lines of each file say how to use it. Read those before the code.
- What has been proven is proven **without Studio**. Look at everything once in Studio, on the smallest phone it offers, before you publish.
