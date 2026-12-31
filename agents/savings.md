# What really saved money and time

**Good for:** picking the two or three changes that pay, instead of trying twenty. Only measured numbers stand in the
tables. Why things cost what they cost: [saving-cost.md](saving-cost.md).

**Begin with the first line of each table.** They brought the most, and each takes ten minutes to copy.

## Money: working with agents

"Weighted tokens" count each kind by its price against fresh input: read again 0.1, stored 1.25, written 5.

| What we did | Before | After | How to copy it |
|---|---|---|---|
| **Helpers stop at 200,000 tokens**, one job each (before: no limit) | a step of a helper cost 72,600 weighted tokens | 23,000 | The number in every brief: "commit after each point, stop at 170,000". As a lock: `call-cap.mjs` in [../tools/agent-hooks](../tools/agent-hooks/README.md) counts the calls of each helper |
| the same, for the whole job | the middle helper: 2.9 million, 42 steps | 1.1 million, 46 steps | Smaller jobs; the rest goes to a fresh helper with a note ([memory-and-handoff.md](memory-and-handoff.md)) |
| the same, where the cost lies | 92 % in steps that carried more than 200,000 | 10 % | Look yourself: [../tools/agent-cost](../tools/agent-cost/README.md) with `--limit 200000` |
| **A written recipe and ready parts** for a thing we make again and again | 5 million for each piece (the first ones, which also found the way) | 2.2 million | After the second piece of a kind, let the helper write down how it is done. Name that file in the next brief |

Measured in one of our games: 245 helpers without the limit, 187 with it. The jobs were not the same ones, so take it as
"about a third for each step", not as a law.

**What the limit cost us:** in one round five of nine helpers ran into it, one before it had built anything. It had only
read. Since then the brief names files and lines, and says: search first, no output over 4 KB, begin building after
40,000 tokens at the latest.

**What is dear now:** the lead. In the last days we measured, one single chat that led all the others for 6,900 steps took
half of everything. A new chat for the lead with each version is the next thing to do; we have not measured it yet.

## Time: tests

| What we did | Before | After | How to copy it |
|---|---|---|---|
| **Run only what has changed** (this kit's code, when it had 17 specs) | 5.5 s | 0.2 s after a change in one file | [../tools/fast-tests](../tools/fast-tests/README.md) |
| **Take away the causes** in the tests of a whole game: 3,771 checks, all still there | 8,748 s of computing, 22 min | 4,549 s, 11 min (7 at once, both times) | The table of causes in [fast-tests](../tools/fast-tests/README.md#if-single-specs-are-slow) |
| One model changed: look over that one, and once what holds for all | 199 s | 39 s | One spec for each thing, not one for all things |
| A second start of the game in the same process, with code and pictures kept | 7.2 s | 4.4 s | Processes that stay and take one spec after another |
| `getfenv(0)` taken out of a helper | sums 4 to 5 times as slow | normal | It switches off Luau's fast ways for the whole process |

The same way of looking, in another project of ours (Python and JavaScript, no test removed):

| What | Before | After |
|---|---|---|
| Python tests, one after the other | 221 s | 78 s |
| the same with 8 workers | 221 s | 18 s |
| JavaScript tests | 176 s | 104 s |
| one start of the test program | 7.1 s | 1.0 s |
| the slowest test file | 87 s | 3 s |

**How to look:** profile first, then change the largest cause, then measure old and new right after each other on the same
computer. The usual causes, most frequent first: the same work done again for every test; everything loaded and one thing
used; real waiting (sleeps, retries); real network; a new process for each call. Only then: more at once.
**Stop** when no single cause is over 5 %, or two repairs in a row brought less than 3 %.
**Prove it:** same number of checks as before, and one planted fault for every shortcut.

## The rule for tests that came out of it

| When | What runs |
|---|---|
| while building | nothing but the type check |
| when a check is needed | only the specs of what was changed. Saves, money and server rules: always theirs |
| before a version goes out | everything, once, on exactly that commit, by the lead |

Helpers never start the whole run. On one day before this rule we counted about 20 whole runs, each with over two hours of
computing. We have not counted since, so there is no "after" here.

## Helps, but we have no number

- Screens and buttons without Studio ([dry-look](../tools/dry-look/README.md), [every-button](../tools/every-button/README.md)): seconds for a round, and several helpers at the same time.
- One Studio window that stays open and gets the changed scripts, instead of a new one for each look.
- Several Studio windows: each helper its own place file and its own window, found by the file's name; it closes only that one. Frame rates measured beside other windows are too low.
- The same decisions on one page instead of twenty questions in the chat ([review-page](../tools/review-page/README.md)).
- A smaller model for what is laid down. Nine tenths of our cost was still the large one, so we cannot say what it saves.

## What went wrong, and the rule that came of it

| What happened | The rule |
|---|---|
| A branch with green tests lacked the last public release. It would have put players on the test saves | Each helper starts from the tag of the live version; [before-publish](../tools/before-publish/README.md) asks again |
| Three helpers each planned a large test run of their own, on top of a wait that was already two hours | "No whole run" stands in every brief |
| A check looked whether a button was **there**. The button was dead | A check of a button taps it and looks for what has **changed** |
| A test run counted for a commit that somebody was still editing | A whole run gets a folder of its own (a git worktree) that nobody works in |
| A timer that woke the lead every few minutes, each time with its whole chat | No timers. A helper that ends wakes the lead anyway |
| A drawing script opened the browser window on the screen for every picture | Draw with a browser without a window (Playwright's headless shell) |
| The computer crawls although it is hardly computing: on a Mac, `fseventsd`, which tracks changed files, can grow to many gigabytes when helpers make and delete many folders | When it is slow, look at the memory first: `top -l 1 -o mem -n 5`. A restart of the computer clears it |
| Every helper asked before it removed files, and nobody was there to answer | Commands without variables or wildcards in what they remove ([many-helpers.md](many-helpers.md#commands-that-need-no-approval-prompts)) |
