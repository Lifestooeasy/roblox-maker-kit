# Economy

Your economy is how things come in, how they go out, and how long each step takes.

## Sources and sinks

| Source (comes in) | Sink (goes out) |
|---|---|
| the main action, quests, daily gift, offline earnings | upgrades, new areas, crates, looks, entry fees |

- More sources than sinks: money piles up and rewards mean nothing.
- Sinks too big: players hit a wall and leave.
- **Start with one currency.** Add a second only for a clear job, for example a rare one for looks.
- Cap offline earnings, for example at a few hours.

## Growing costs

Each level costs a bit more than the last:

```
cost(level) = base × growth ^ level
```

`level` is how many you already own. Typical `growth` is 1.07 to 1.5 (a starting range, test yours).

With `base = 40`, `growth = 1.22`:

| Level owned | 0 | 5 | 10 | 15 | 20 | 25 |
|---|---|---|---|---|---|---|
| Next costs | 40 | 108 | 292 | 790 | 2,134 | 5,768 |

If income grows **by the same amount** each level (+2 per level) while cost grows **by the same factor**, each step takes longer than the one before. That is what you want, up to a point. When a step gets too long, give something new: a new area, a multiplier, or a fresh start with a bonus ("rebirth").

**Time to the next step = cost ÷ income per minute.** Keep a list of these waits. Early ones under a minute, later ones a few minutes (a guess to start from).

## Simulate before you build

A spreadsheet or 30 lines of code answer "how long until X?" in seconds.

```python
value = lambda h: 5 + 2*h          # coins per action, upgrade level h
SECONDS = 4                        # one action
cost = lambda h: round(40 * 1.22**h)

t = coins = h = 0
while t < 30*60:                   # 30 minutes of play
    t += SECONDS
    coins += value(h)
    while coins >= cost(h):        # this player buys as soon as possible
        coins -= cost(h)
        h += 1
        print(f"level {h} at {t/60:.1f} min")
```

Then make it better:

1. **Several kinds of player:** slow, average, fast; free and paying. Look at the middle result, and at the slow one.
2. **Random things:** run a few hundred times with different seeds.
3. **One source of numbers:** let the simulator read the same config file the game uses, so they cannot drift apart. In one of our games the rule code itself was run by the simulator.
4. **Test the checker:** feed it a wrong number on purpose and see that it complains.
5. **Compare with reality** after release. A simulation shows whether a curve is sane, not what people do.

## Change numbers without a new release

Put prices, rates and odds in one config. Roblox has [experience configs](https://create.roblox.com/docs/production/configs) for changing values on live servers.

Never take away what players already earned. Change how fast new things come instead.
