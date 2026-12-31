# Where new players leave

**Good for:** finding the one place in your first minutes that costs you most, before you build anything new.

## What we measured

Two versions of the start of one of our games. Small numbers: take the order of the losses, not the shares. Each share is of those who loaded that version.

| Step | First version | Later version |
|---|---|---|
| Loaded | all | all |
| Played the first round to its end | all | all |
| Took what it gave | all | **three quarters** |
| Went on to the place to improve | three quarters | nearly nine tenths |
| Improved something | more than half | **a fifth** |
| Played a second round | a quarter | not read |

The place to improve could be reached without taking the reward, so the later column goes up again there. In the later version more than half had left within a minute, and all within ten.

What it told us:

- **The first round was not the problem.** Everybody finished it. We had polished the part that worked.
- **They were lost between the first and the second round.** Reward page, the way back, the place to improve, a menu: many presses and a long walk until the fun came again.
- **Full pockets.** In the first version most left with a reward they had never opened, and half with enough money for an upgrade they never bought. Nothing on the screen had told them.

## What follows

1. **Put the second round right after the first.** We cut the way to a few presses and no walk. Upgrades and shops come after it. (New: whether more stay is not measured yet.)
2. **Open the first reward on the spot**, not in a bag on another page.
3. **Win the second round too.** A beginner who loses at once has no reason for a third.
4. **Show what lies in the pocket**: a number on the bag, "Upgrade" that lights up when there is money for it.
5. **One button after a win.** But never let it change its meaning under the finger: whoever taps "Open" three times quickly must not land in a new round.

## Measure it yourself

- Log each step once per new player with [funnel events](https://create.roblox.com/docs/production/analytics/funnel-events), in the order in which it really happens.
- **A funnel only counts a step after the one before it.** A step that people can skip or do in another order looks far worse than it is. Leave it out, or log it as an event of its own.
- [tools/read-funnel](../tools/read-funnel/README.md) prints it as plain text and names the step that loses most.
- When you change the order, give the funnel a **new name**. Otherwise old and new players are mixed.
- Custom events can come one or two days late. "0" for everybody usually means "not in yet".
- Log the last button before leaving, and how long the player had stood still.
- Compare days with similar players: people from an ad behave differently from friends.
- With 20 players one is 5 percent. Look for the step that loses half, ignore the rest.

Before that: [the first ten minutes](first-ten-minutes.md). How the guide should behave: [guide-that-suggests.md](guide-that-suggests.md).
