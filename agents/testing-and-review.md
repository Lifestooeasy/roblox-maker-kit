# Testing and review

**Good for:** knowing that the game works, instead of believing it. An agent says "done, everything passes" in the same friendly voice whether it is true or not.

When to do what: while building only the type check, then everything once at the end of the wave. Why: [quick-and-dirty.md](quick-and-dirty.md).

## Four kinds of checks

| Check | Finds | Takes | When |
|---|---|---|---|
| **Types** (`luau-lsp analyze`) | Wrong names, missing fields | Seconds | After every change |
| **Rules** (plain Luau tests, without Studio) | Wrong prices, odds, rewards, old saves that do not load | Seconds to minutes | At the end of a wave. Saves and money at once |
| **In Studio** | Errors at the start, things that only happen with real parts and players | Minutes | After joining |
| **Walk** (somebody plays) | What is confusing, ugly, dull | As long as a new player plays | Before publishing |

No check replaces the next one. All rules green and the start button behind the chat: both can be true at once.

## Rules you can test without Studio

Keep prices, odds and rewards in modules that call nothing from Roblox. Then a test is a few lines and runs with [Lune](https://lune-org.github.io/docs) on your computer:

```lua
local Prices = { base = 40, growth = 1.22 }

local function upgradeCost(level: number): number
	return math.floor(Prices.base * Prices.growth ^ level)
end

assert(upgradeCost(0) == 40, "first upgrade costs 40")
assert(upgradeCost(10) > upgradeCost(9), "each one costs more")
print("prices: ok")
```

Test first what hurts most:

1. **An old save loads** and nothing is missing. Keep one made-up save of every version you ever published.
2. **A purchase gives what it says, once.** Report the same purchase twice: still once.
3. **The odds** add up to 100, and 100,000 draws come close to what the screen shows.
4. **The server says no:** too few coins, a level not reached, a negative amount, a wrong type, ten requests at the same moment.

A ready-made frame for tests is in [../code](../code), helpers for checks inside Studio in [../tools/studio-kit](../tools/studio-kit).

Slow? [../tools/fast-tests](../tools/fast-tests/README.md) runs only the specs for which something has changed.

## A check must be able to fail

The most common useless test is one that is always green. It tests an empty list, or it never ran.

- Break the thing once on purpose. Does the test turn red? If not, throw it away or repair it.
- "0 tests, 0 failures" is a failure.
- "The button is there" is not a check. Tap it and look for what has changed. [../tools/every-button](../tools/every-button/README.md) does that for every button of your screens.
- The report shows the last line with the numbers ("42 passed, 0 failed") and it is **newer** than the last change.
- Never let an agent make a test weaker so that it turns green. Say it in the brief.

## The full run

Once, at the end, by one runner (a script or a small agent), not by each builder:

1. Everything goes into a file. Into the chat come only the failing lines.
2. Sort each red line: **game wrong** / **test knows an old number** / **tests something hidden** / **computer was too busy**.
3. Repair the first kind. Change the number in the second. Move the third kind away. Run the fourth again alone.
4. Look for the shared cause before you repair twenty lines one by one.
5. Run everything again. Only a run that is green **as a whole** counts.

A form for the tester: [templates/brief-tester.md](templates/brief-tester.md).

## Review with fresh eyes

An agent does not see its own mistakes: it still believes the thoughts that led to them. So take a **new** agent. Give it the change and the goal, not your opinion. "I think it is fine, please check" brings back "it is fine".

- Large model. In our trials smaller ones missed the worst faults.
- It only reads. It repairs nothing.
- It brings **real faults**: what breaks, for whom, how to make it happen, which line. No taste.
- Limit it: the ten worst at most.
- Ask by area, one after the other: saves, money, what the server believes, what happens when somebody leaves in the middle, two players at the same moment.
- Check each find before you have it repaired. Some of them are wrong.

A form: [templates/brief-reviewer.md](templates/brief-reviewer.md). In Claude Code there is also `/code-review` for the current changes.

## The player who does not obey

Tests do what the maker had in mind. Players press Back in the middle of a lesson, open two windows, leave during a
purchase. So let one made-up player press **anything there is, at any time**, always the same way for the same seed, and
ask only: no error, and never more than 12 seconds without a button that works. The end of
[every-button](../tools/every-button/README.md) does it for screens. Do the same with your tutorial: ignore what it says.

## The walk through the real game

Not a test of functions. One question: **does somebody who knows nothing find their way?**

1. A new player: empty save, screen of a phone. In Studio you can choose the device ([ways of testing](https://create.roblox.com/docs/studio/testing-modes)).
2. From the first second. No shortcuts, no test commands.
3. Say aloud (or write) every ten seconds: what do I see, what do I believe I should do?
4. Note each moment in which you wait, search or guess. With the time.
5. Then once with an **old** save: is everything still there?
6. Then with two players: do they see each other's things? What if one leaves in the middle?
7. Read the output window. Red lines count, even if everything seemed to work.

An agent can do much of this through its connection to Studio: start, walk, press, take pictures, read errors. What it cannot tell you is whether it is **fun**. For that you need a person, best of all one who has never seen the game. Watch and say nothing.

Pictures: a picture costs much and proves little. Measure what can be measured (is the button inside the screen? do two overlap?), and look at one sheet with several small pictures. A cheap model can compare them with a list: [../tools/picture-judge](../tools/picture-judge).

## Before you believe "it works"

- [ ] I have seen the line with the numbers, and it is newer than the last change
- [ ] Saves, money and server rules have been tested, not only "looked at"
- [ ] An old save has been loaded
- [ ] Somebody who did not build it has read the change
- [ ] Somebody has played from the first second, on a phone screen
- [ ] What was **not** tried stands in the report
- [ ] What gets published is exactly what was tested, and contains what is live now ([../tools/before-publish](../tools/before-publish/README.md))

Saves and purchases behave differently in a published game. Test them there too, in a **private** one, before anybody is invited: [../marketing/launch-checklist.md](../marketing/launch-checklist.md). Speed on weak phones: [../performance](../performance).
