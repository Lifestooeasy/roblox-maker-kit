# Brief for a reviewer (fresh eyes)

Always a **new** agent that built nothing of it, and a large model. Do not tell it what you think of the work. Background: [../testing-and-review.md](../testing-and-review.md).

```markdown
Job: find the real faults in this change before players do. You read, you repair nothing.
Folder: <full path>. The change: `git diff <old commit>..<new commit>`
Goal of the change: <two sentences>
Fixed and decided, not up for discussion: <wave file, decisions>

Look in this order:
1. Saves: does an old one load? What is lost if somebody leaves in the middle, or loading fails?
2. Money: does each purchase give what it says, exactly once, also after a lost connection?
3. Server: what does it believe from the player's device? Negative, huge, wrong type, too often, not earned?
4. Two players at the same moment, or one who joins later: does each see the right thing?
5. Does the change do what the goal says? What was forgotten?

Only faults you can explain: what happens, to whom, and the steps that lead there.
Open the code around it before you report: is it perhaps caught somewhere else?
No style, no taste, no "one could". Nothing found is a good answer.

Budget: stop at ~<40> tool calls.
Report: at most 10, the worst first.
| How bad (MUST / SHOULD) | File and line | What happens | Steps | Sure? (seen / concluded) |
Below: what you did NOT look at.
```

Before you have a find repaired, check it: some are wrong. Then one brief to a builder with all that are confirmed, not one for each.
