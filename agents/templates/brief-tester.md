# Brief for a tester (end of a wave)

For the one full run and the mending of what it finds. For the walk through the game use the second form. Background: [../testing-and-review.md](../testing-and-review.md).

## Run and mend

```markdown
Job: the tests are right again, and we know which faults the GAME has.
Folder: <full path> (branch <name>)
What changed in this wave: <three lines, or the wave file>
Players can no longer reach: <hidden screens and systems>
The full run lies in: <run.txt>. Lines with FAIL count. Do not run everything again, I do that.

For each red test, decide within a minute:
1. Does it test something a player can no longer reach? Move it to tests/old/. No repair.
2. Is the GAME wrong? Repair the game, the shortest way. Name it in your report: this is what we are looking for.
3. Does the test know an old number or name? Change it to the new one.
Look for the shared cause first: one often explains twenty lines.

Never make a test weaker so that it turns green. These stay in full, whatever it takes:
saves / purchases (what it says, once) / odds (shown = drawn, sum 100) / the server says no.

One test alone: `<command>`. Output: only the failing lines, at most 40.
Commit after each group. Never: publish, push, spend, weaken, stop programs of others.
Budget: stop at ~<80> tool calls. At the limit: commit, report, stop.

Report, at most 150 words:
GREEN (numbers) / MOVED AWAY / REAL FAULTS found and repaired / STILL RED (names, suspected cause)
```

## Walk through the game

```markdown
Job: play as somebody who has never seen this game, and write down where it hurts.
Place: <a copy, not the live one>. Save: <empty / old>. Screen: <phone, upright or across>.
Way: from the first second to <first upgrade / second level>. No test commands, no shortcuts.

Every ten seconds: what do I see, what do I believe I should do now?
Note with the time: each moment of waiting, searching, guessing; anything covered or cut off; each red line in the output.
Repair nothing. At most <6> pictures, together on one sheet.

Budget: stop at ~<50> tool calls.
Report, at most 150 words, sorted:
MUST (stops the player) / SHOULD (makes the player stumble) / LATER. Each with place and time.
Also: which part you could NOT reach or try.
```
