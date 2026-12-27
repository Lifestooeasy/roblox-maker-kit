# Memory and handing over

**Good for:** stopping today and going on tomorrow, or giving a job to a fresh agent, without explaining everything again.

A chat forgets. It is cleared, it is shortened when it gets too long, or a new agent starts with nothing. What must last belongs in a **file in your project**, under git.

## Where what belongs

| What | Where | How long |
|---|---|---|
| Rules that always hold | `CLAUDE.md`, read at every start | Under 200 lines, better 50 |
| Rules for one kind of job | A skill, read only when needed ([template](templates/skill/SKILL.md)) | One page |
| Where we are, what comes next | `docs/HANDOFF.md` | One page, written anew each time |
| What was decided, and why | `docs/DECISIONS.md` | One line for each decision, never thrown away |
| What is broken or ugly | `docs/MENDING.md` | Lines go when they are done |
| How one area works | `docs/maps/<area>.md` ([form](saving-cost.md#2-a-map-instead-of-reading)) | One page |
| What the code does | In the code. Do not write it down a second time | |

One place for one thing. If the price of a chest stands in three papers, two of them will soon be wrong.

Claude Code also keeps [notes of its own](https://code.claude.com/docs/en/memory) about how you like to work. That is handy, but it lies on your computer only, and nobody else sees it. Whatever the **game** needs belongs in the project.

## The handoff note

Write it **before** the chat is full, not after. At the latest at the end of the day, before `/clear`, before a change of builder.

> Write docs/HANDOFF.md for somebody who has never seen this chat. Use templates/handoff.md. At most one page. Then commit.

It has seven parts ([template](templates/handoff.md)):

1. **State in one sentence.** "Chests work, not published, full test run green."
2. **Where it lies.** Folder, branch, last commit.
3. **Done**, with the proof.
4. **Half done**: exactly where it stopped.
5. **Decided, and why.** Otherwise the next one starts the same discussion again.
6. **Open questions**, each with your own suggestion.
7. **Next steps**, the first one so clear that one can start at once. And the traps.

The most forgotten part is the **why**. "Casting has no miss" is a state. "Casting has no miss, because new players gave up after three empty hooks" keeps the next agent from building one.

### Good or bad?

| Bad | Good |
|---|---|
| "Worked on the album" | "Album shows 12 places. Missing: the count at the top" |
| "Some tests fail" | "2 of 42 red: `album opens`, `album closes`. Cause: button renamed" |
| "Go on as discussed" | "Next: write the count into Album.luau, function `header`" |
| "Yesterday", "the new version" | A date, a commit |
| Three pages | One page, links to the rest |

**The test:** open a fresh chat and say only *"Read docs/HANDOFF.md and tell me what you would do first."* Is the answer right? Then the note is good. If it asks or searches for long, mend the note, not the answer.

## Handing over in the middle of a job

A builder reaches its budget. It commits, and writes into its report or into a short note in its folder:

```
FOLDER: ../raft-art, branch art, last commit 9b21e07
DONE: 8 of 12 figureheads (list: src/shared/shapes/)
MISSING: whale, lantern, comet, crown
HOW: copy the form of gull.luau; at most 25 parts; front looks to -Z
TRAP: the glow must be off on weak devices, see `gull`, line 31
```

The fresh one gets this, plus the original brief. It does **not** get the whole old chat.

## Decisions

Agents change every day, you do not. So your decisions must be written where all of them see them.

- **Write it down at once**, in the same minute, with the date and the reason.
- The newer decision replaces the older one. Mark the old one as "replaced", do not leave both standing.
- If two decisions contradict each other, the agent stops and asks. It does not pick one.
- In a brief go only the decisions that touch this job, not the whole list.

**Questions to you** come collected, not one by one. Each with a suggestion, so that "yes to all" is a possible answer: [templates/decisions.md](templates/decisions.md). What you already decided is not asked again.

## When a chat gets long

- Claude Code shortens long chats by itself. Details get lost then: numbers, reasons, the third of four wishes.
- After that, let it read `CLAUDE.md`, the wave file and the handoff again before it decides anything.
- Better: do not let it get that far. New topic, new chat. The lead too starts afresh after each published version.

## Traps

- **A note is a claim, not the truth.** "Test tool is in tools/" may be old. Let the agent look before it relies on it.
- **Notes that only grow.** What is finished goes out. Git remembers it anyway.
- **Secrets in notes.** Keys and passwords never, not even "for now". See [safety.md](safety.md).
- **Notes in a temporary folder.** After a restart they are gone. Project folder, commit.
- **Everything into `CLAUDE.md`.** It is read and paid for at each step of each agent. Once a month throw out what nobody misses.
