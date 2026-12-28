# progress-simulator: prices from the times you want

You know **when** a player should reach each step ("the second cave after six minutes"). This finds the **prices**: it
lets a few hundred made-up players play your progress, some keener than others, and reads what they have in hand at
the wished minute. Seconds instead of evenings of testing.

```
lune run run pebbles.luau              # from this folder: plays with the prices in the file; WRONG = off its minute
lune run run pebbles.luau 400 solve    # finds the prices, then tries them on new players
lune run sim.spec                      # the tests, with one price made wrong on purpose
```

## Your game

Copy [pebbles.luau](pebbles.luau), a made-up digging game:

| Field | Meaning |
|---|---|
| `step` | seconds of play that one turn stands for (one dig, one roll, one round) |
| `earn(p, random)` | coins from one turn; `p.add` from tools, `p.mult` from goals reached |
| `upgrades` | things bought again and again: `price`, `grows` (times for each one more), `add`, `most` |
| `patience` | a player buys an upgrade that pays for itself within so many seconds |
| `goals` | in order: `name`, `minute` wished, `mult` on income, `price` |
| `keen`, `within` | share of a turn the slowest and keenest player get; how far off its minute a goal may be (0.1) |

If your income comes from real rule modules, call them inside `earn`, so the simulator and the game cannot drift apart.

**What it cannot tell you:** whether the wished minutes are fun, when people leave, what they really buy, or how
offline earnings, gifts and boosts change the pace unless you put them into `earn`. Check the times against your own
live numbers once you have players.
