# Decisions for the owner

Two lists. The first is for **asking**, the second for **remembering**.

## 1. Questions, collected

Rules for the agent that writes it:
- Collect, then ask once. At most 15.
- Only what the owner alone can decide: taste, money, publishing, direction. Look into the list of decisions first: what stands there is not asked again.
- Each with a suggestion and its reason, so that "yes to all" is a possible answer.
- Plain words. No file names, no jargon. What the player would see.
- Say what happens if no answer comes. For money, publishing and deleting that is always: **nothing happens**.

```markdown
# Your decisions, <date>
Answer "yes to all", or the numbers you want changed.

| # | Question | My suggestion, and why | Else | If you say nothing |
|---|---|---|---|---|
| 1 | How long does opening a chest take? | 3 seconds, a tap skips it: it happens often | 6 seconds, for more tension | I build 3 |
| 2 | May others see your album? | Yes, showing off is the reason to collect | Only friends | I build yes |
| 3 | Publish tonight? | Yes, everything is green | Tomorrow | **I do not publish** |
| 4 | An ad for exactly <amount>? | No, first see whether people stay | <amount> | **I spend nothing** |
```

## 2. What is decided

`docs/DECISIONS.md`. Written down in the same minute, newest first, nothing is ever deleted.

```markdown
| Date | Area | Decided | Why | State |
|---|---|---|---|---|
| <date> | chest | opens in 3 seconds | testers tapped impatiently at 6 | holds |
| <date> | chance | shells are never sold | chance stays free | holds |
| <date> | chest | opens in 6 seconds | first guess | replaced on <date> |
```

- Two that contradict each other and both "hold": stop, ask.
- "Yes, publish" is an answer for one time, not a decision for always. It does not belong in this list.
- In a public project: no names, and nothing said word for word.
