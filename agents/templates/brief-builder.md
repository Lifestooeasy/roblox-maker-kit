# Brief for a builder

Fill in every `<...>`, delete nothing. Name the model when you start the agent. How to write a good one, with three filled-in examples: [../dispatching.md](../dispatching.md).

```markdown
Job: <what a player can do afterwards that is not possible now>
Why: <what this is for, from the player's seat>
Folder: <full path> (branch <name>). Work only there.
Read first: <wave file>, <map of the area>. Nothing else before you begin.

Where:
- <file>, function <name>: <what happens there today>
- Copy the form of <a file that already does something similar>
My suggestion: <how I would do it, because ...>. Tell me if that is wrong.

Fixed, do not change: <numbers, names of requests and save fields, or "see wave file">
Yours: <files>
Not yours: <files or areas of others>. If you need something there, write it into your report.

Must hold:
- <what must be true, in a form one can check>
- An old save still loads. The server decides about coins, items and odds.

How: quick and dirty. The shortest way that works for a new player. Read little, print little.
No tests written or run, only the type check. Write the first file as soon as you know enough for it.
Commit after each step, naming the files.

Never: publish, push, spend, upload, open Studio, stop programs of others, delete what is not yours,
`git add -A`, `git stash`, `git reset --hard`, read secrets.

Done when: `<type check>` says "<types: ok>" and <one thing one can see>.
Budget: stop at ~<60> tool calls. At the limit: commit what works, report, stop.

Report, at most 100 words:
DONE (last commit) / CHECK (last line of the command) / LEFT / OTHERS MUST KNOW (names, fields) / NOT TRIED
```

For the exceptions (saves, money, odds, server rules) replace the line about tests with:

```markdown
Write exactly these tests, and run only them: <old save loads; same purchase twice gives once; ...>
```
