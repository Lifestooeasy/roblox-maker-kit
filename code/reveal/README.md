# Reveal: a cube that hops, cracks, falls open and lets something out

About three seconds, skippable with one tap, made to feel like unpacking a present and not like a slot machine.

| File | What it is |
|---|---|
| `src/Reveal.luau` | The timing as one function of time, and the odds as text. No Roblox |
| `example.client.luau` | A cube, a beam and a ball in the starter place (R to start) |
| `reveal.spec.luau` | The tests: `lune run tests/run reveal` from `code/` |

## Roblox's rules about chance
If something random can be got for Robux, **directly or through a currency that Robux buys**, then:
- show the **real odds of every outcome before** the player pays, and
- ask [PolicyService](https://create.roblox.com/docs/reference/engine/classes/PolicyService) whether this player may be offered paid random items at all (`ArePaidRandomItemsRestricted`), and offer them nothing random if not.

The rules in full, which change: [paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items). Read that page, not this summary. The draw itself and its honest chances: [random-draws](../random-draws/README.md).

## Not like gambling
- No spinning reel, no wheel that slows down, **no near miss**. The cube does not show what it might have been.
- The same show for a common and a rare thing. No longer drum roll to raise hopes.
- The server has decided and saved the result before the first hop. Leaving in the middle loses nothing.
- Short, and skippable from the first moment. No "open again" button under the finger when it ends.

## How
`Reveal.pose(t)` says where everything is at second `t`, so there are no chains of tweens to cancel, and skipping is `pose(Reveal.LONG)`. Walls turn about their lower edge; the beam is one neon cylinder that dims when the thing is up.

## Traps
- The odds text must come from the same numbers as the draw. Two lists drift apart.
- A neon beam is bright on a phone at night; try it in your own lighting.
- Tested in a terminal. **Not tried in Studio in this form.**
