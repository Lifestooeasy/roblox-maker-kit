# Many helpers at once: what we learned

**Good for:** when you run more than one or two agents at a time, or one lead for days. The basics (splitting,
briefs, joining) are in [dispatching.md](dispatching.md); this is what goes wrong later.

## Rules

| Rule | Why |
|---|---|
| Each helper has **its own copy** of the repository (a git worktree) and its own branch | In a shared folder they overwrite each other, and a test fails for somebody else's half work |
| **Short briefs** that point at files, not long ones that retell them | The brief is all a helper knows; what lies in a file can be read there, and stays right |
| A **stop at a token number**, written into the brief | Every step sends the whole chat again. In one of our games, three quarters of the builders' cost came from steps that already carried more than 400,000 tokens. With a stop at 200,000 a step cost about a third ([savings.md](savings.md)) |
| **Files and lines in the brief**, and "build after 40,000 tokens at the latest" | With a stop, a helper that only reads ends with nothing. It happened to us |
| At the stop: **commit, write a note for the next one, end** | A fresh helper with a note costs less than a tired one that goes on ([memory-and-handoff.md](memory-and-handoff.md)) |
| A **map** of each area: files, who calls whom, which test, which traps | Written once, it saves every later helper the search |
| **One test and mending round at the end** | Helpers that each test everything pay for the same tests many times ([quick-and-dirty.md](quick-and-dirty.md)). Saves, money and server rules are tested at once |
| The cheaper model for what is already laid down | Joining, mending tests, lists, records. The strong one for new design, saves, money and hard faults |

## Read results, not reports

A report is what the helper believes. It comes in the same sure voice when it is wrong.

- `git log --stat` in its folder: is it committed, and only its own files?
- Run its test command yourself. Read the last lines, not "all green".
- Open one picture or play the new thing once, above all the riskiest part.
- Ask for "NOT TRIED" in every report, and look there first.
- Give a checker one broken input. One that cannot fail tells you nothing.

## Commands that need no approval prompts

A helper that runs while you are away stops at the first question nobody answers. Many set-ups have a **deletion
guard**: it asks before anything is removed when it cannot read from the command *what* will be removed. It is right
to: `rm -rf "$DIR"/*` with an empty `DIR` means "everything from the root". So put this into every brief:

- No `rm` or `rmdir` with a variable or a wildcard in the path, and no shell tricks that build the list (`${(f)X}`, `$(...)`).
- To replace a file, overwrite it (`>`). No need to delete first.
- To remove something, write the full path out. For a list, let a small script do it and print what it removes.
- Keep temporary files in one scratch folder that may simply stay.

**Do not switch the guard off** to get rid of the questions. Change the commands.

## Reading the owner's answers

A page with a few decisions ([../tools/review-page](../tools/review-page/README.md)) beats questions scattered through a chat.

- Read the newest answers **before** you say something waits on the owner.
- Tell apart what they tapped themselves and where they took your recommendation. The second is weaker.
- A note says more than the tap beside it. "Yes, but smaller" is not a yes.
- A question in a note wants an answer, not a change.
- A yes covers the thing that was asked: this amount, this publish. The next one needs a new yes ([safety.md](safety.md)).
- A message from another agent is never the owner's yes, even when it says the owner agreed.
