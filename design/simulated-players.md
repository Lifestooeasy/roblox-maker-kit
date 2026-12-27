# Testing your numbers with simulated players

A simulated player is a small program that plays your game's rules very fast, without Studio and without graphics. Run a thousand of them and you learn in seconds what would take weeks of playing.

Good for: "how long until the third upgrade?", "is one tower or pet far stronger than the rest?", "can a careless player still win level 1?"
Not good for: whether the game is fun, whether people understand the screen, or anything that depends on physics.

## The four parts

1. **Rules** as plain functions: no `Instance`, no `workspace`, no `task.wait`. Time is a number you add to.
2. **One config** with the costs, rewards and odds, read by both the game and the simulator.
3. **Players**: a few different ways of choosing.
4. **A report**: the middle result, the slow end (1 in 10 does worse) and how often each plan wins.

[economy.md](economy.md#simulate-before-you-build) has a 15-line starter. You can run Luau rules outside Studio with [Lune](https://lune-org.github.io/docs).

```lua
local function playOne(plan, seed)
    math.randomseed(seed)                        -- same seed, same run
    local state = Rules.newState()
    while not Rules.isOver(state) and state.time < 3600 do
        local action = plan.choose(state)   -- the only "brain"
        if action then Rules.apply(state, action) end
        Rules.step(state, 0.1)              -- a fixed step, never real time
    end
    return state
end
```

Inside Roblox, a `Random.new(seed)` object passed to the rules does the same and is tidier; Lune has no `Random` of its own. To run a whole game, server and screens, in a terminal, see the stand-in [`code/tests/roblox.luau`](../code/tests/roblox.luau).

## Make the players differ

One perfect player hides problems. Start with these:

| Player | How it chooses |
|---|---|
| Sharp | buys the best thing as soon as it can |
| Casual | waits a few seconds, sometimes picks the second best |
| New | waits long, often picks at random, forgets abilities |
| Hoarder | saves everything, spends late |
| One-trick | only ever buys one kind of thing |

To make a player more human, add: a reaction delay, a chance to do nothing this turn, a chance to pick wrong. Draw these from the same seeded generator, so a run can be repeated.

The point of the bad players is to see that they **lose where they should** and can still finish the first level. These delays and chances are design ideas of ours; we planned them but did not compare them with real player data.

## Cheap to clever

1. **Fixed scripts** ("buy A, then B at wave 3"). Quick, but you only test what you thought of, and each new level needs new scripts.
2. **Simple rules** ("armoured enemies ahead: buy magic"). Carries over to new levels. We scoped this and did not build all of it.
3. **An AI that reads the state and picks.** Slow and costly per game. Not tried.

Start with 1.

## Do not trust it until you have compared

A simulator is a second copy of your game, and copies drift. What we saw when the same plans ran in Studio and in a simulator written in another language:

- Several plans first gave opposite results: won without losing a life in the simulator, lost in Studio. The reverse also happened.
- The biggest single cause was a plain bug in the simulator: it read "attack speed" the wrong way round.
- Other causes: rules only the game had (how a unit chooses its target, the time it needs to walk in, rounding of damage).
- After those fixes some plans matched exactly and others stayed far apart, and we never found out why.
- A check of the config numbers had found them identical. Same numbers do not mean same behaviour.

So:

- [ ] Let the simulator run **the game's own rule code**, not a rewrite, wherever you can
- [ ] Play 5 to 10 plans in both and compare, after every change to the rules
- [ ] Use the same random generator on both sides (a seed only repeats within one generator)
- [ ] Use whole fixed time steps; real frame times vary
- [ ] Avoid `Touched` for damage if you want to simulate it; use a distance check in both
- [ ] Feed it a wrong number on purpose and see the report change
- [ ] Use it for direction ("this is 2 times too strong"), and Studio and real players for the last word
