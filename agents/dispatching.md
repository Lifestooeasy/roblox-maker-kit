# Dispatching: several agents at once, without a mess

**Good for:** a wave of work that splits into parts which do not need each other. You talk to one chat, the **lead**. The lead writes briefs, starts builders, joins their work.

An agent you start knows **only what its brief says**. It has not seen your chat. Thin briefs are the dearest mistake: the builder searches for what you already knew, then builds the wrong thing.

## 1. When to split, and when not

| Situation | Do |
|---|---|
| A change you can describe in one sentence, one or two files | No builder. The lead does it |
| Two parts that touch the same file | One builder, both parts |
| Part B needs the result of part A | One after the other, or fix the seam first (see 2) |
| Three parts, each with its own files | Three builders |
| "Find out where X happens" over many files | One agent that reads and brings back ten lines |
| You do not know yet what you want | Talk with the lead first. A builder cannot decide it for you |

Every new agent costs a fixed amount before it does anything: it loads its rules and finds its way. So a very small job is cheaper in the lead's chat. A good size for one builder: **one area of the game, one evening's worth for a person.**

Start with two builders. Go to three or four when joining them feels easy. More than that and the lead is the bottleneck, and your computer too.

## 2. Fix what is shared, before anybody starts

Write one short **wave file** that every builder reads first. It holds:

- **Goal** of the wave, in two sentences, from the player's view.
- **Numbers that several need:** sizes, prices, odds, seconds.
- **Names at the seams:** requests, events, fields in the save, names of modules. If one builder asks the server for `OpenChest` and the other calls it `RollChest`, both are "done" and nothing works.
- **Who owns which files.** Each file has one owner. Nobody edits a file of somebody else; they write in the report what they need.
- **What stays as it is.** Save version, old screens, controls.

Shared files that everybody wants to touch (the config, the list of requests, the start-up script) are the usual trouble. Two ways: the lead writes all their new lines **before** the start, or one builder owns the file and the others report their lines.

## 3. A folder for each builder

Two agents in one folder overwrite each other. Git can give each its own folder with its own branch; all share one history. That is a **worktree**.

```sh
# in the game's folder, once for each builder
git worktree add ../raft-chests -b chests
git worktree add ../raft-album  -b album
git worktree add ../raft-art    -b art

git worktree list                      # who has what
```

- Only what is committed comes along. Commit first. Files that git ignores (installed packages, build output, tool settings) are missing in the new folder: copy or install them **before** the builder starts.
- Name the folder in the brief with its full path. Check later that the main folder is unchanged.
- When a branch is joined and nothing is left inside: `git worktree remove ../raft-chests`. It refuses if there are changes. Do not force it before you have looked.
- Claude Code can also start an agent in its own worktree by itself. See [worktrees in the docs](https://code.claude.com/docs/en/worktrees).

Roblox Studio is shared too. **One agent at a time in one Studio window.** Builders work on files, the lead (or one tester) has Studio.

## 4. The brief

Seven parts. A form to fill in: [templates/brief-builder.md](templates/brief-builder.md).

| Part | Good | Bad |
|---|---|---|
| **Job**, as a result | "A player opens a chest with 10 shells and gets a figurehead" | "Work on the chest system" |
| **Why**, from the player's seat | "It is the first surprise, about three minutes in" | nothing |
| **Where**: folder, files, lines | "`src/server/Economy.luau`, function `spend`" | "Look around in the project" |
| **Fixed**: numbers, names | "See wave file. Do not change" | "Choose good values" |
| **Not yours** | "`src/client/**` belongs to ALBUM" | nothing |
| **Done when**: one command or one thing to see | "`sh tools/types.sh` says `types: ok`" | "When it works well" |
| **Budget and report** | "Stop at 60 steps. Report in 100 words" | nothing |

- **State your own answer where you have one:** "The roll happens on the server; tell me if that is wrong." Do not ask a builder what would be best.
- **Give the lines you already found.** Reading them again is what you pay for most.
- **Name the model.** Otherwise the builder usually takes the one the lead uses, often the dearest. See [saving-cost.md](saving-cost.md).
- **Things no builder does:** publish, push, spend, delete what is not its own, stop other programs, `git add -A`, `git stash`, `git reset --hard`.

## 5. The budget, and what happens when it runs out

Give each builder a limit it can count: **steps** (tool calls) or the **size it carries** (tokens). A first guess: 60 to 100 steps for a building job, 30 for a review. A long chat gets dearer with every step, because all of it is sent again each time.

Say it in the brief: *"At the limit: commit what works, report, stop."* A sentence is a wish; if the limit must hold, use a hook that counts ([../tools/agent-hooks](../tools/agent-hooks)). The hooks read fixed words from the brief, such as `stop at ~60 tool calls`, `Context pack:` and `Close: <command>`: use exactly those if you switch them on.

Often it runs out in the middle. Then something half comes back. That is normal:

| What comes back | What you do |
|---|---|
| A plan and no code | Good plan? Give it to a **fresh** builder as the "where" part. It starts building at once |
| Half the job, committed | Fresh builder, same folder. The brief: what is there, what is missing, the last commit |
| Half the job, not committed | Look at `git status` and `git diff` in the folder. Commit as "half: ..." first, then as above |
| Much reading, no plan | The job was too big or the brief too thin. Split it, name the files, start again |
| "Nearly done, 5 more steps" | Let the same one go on, if it is still small. Otherwise a fresh one |

A fresh builder with a good note is usually cheaper than a tired one that goes on. The note counts, not the memory of the old chat: [memory-and-handoff.md](memory-and-handoff.md).

**Write early.** Tell the builder to write the first file as soon as it knows enough for that file. One that reads everything first may come back with nothing.

## 6. While they work

- The lead does something useful or ends its turn. Claude Code tells it when a builder is done. Asking again and again "are you ready?" costs a whole reading of the lead's chat each time.
- A short **look** every few minutes is enough: `git -C ../raft-chests log --oneline -5`. New commits? Fine. None for a long time? Ask one question.
- If a decision changes, tell **all** builders it touches, in one sentence, and change the wave file.

## 7. The report

At most 100 words, always the same form. The lead pays for every word it reads.

```
DONE: commit 4f1c2ab. A chest opens, rolls on the server, saves the figurehead.
CHECK: types: ok
LEFT: the 60th-chest rule is counted, but not shown anywhere.
OTHERS MUST KNOW: answer of OpenChest has a new field `sureIn` (number).
NOT TRIED: two chests at the same moment.
```

"NOT TRIED" is the most useful line. A report without it is often too good to be true. Look yourself at the riskiest part, at least once.

## 8. Joining

One branch after the other, never all at once:

1. The one that others build on comes first (server and shared files, then screens, then art).
2. `git merge chests`, then the type check. Clean? Next one.
3. If two changed the same line: read both, keep the meaning of both. Never take "all of mine" blindly.
4. After the last one: start the game **once**, do the new thing with your own hands.
5. What you see goes on the mending list ([quick-and-dirty.md](quick-and-dirty.md)). Do not repair in passing.

## 9. What goes wrong

| What you see | Why | Next time |
|---|---|---|
| Both done, nothing works together | Names at the seam were not fixed | Write the names into the wave file |
| Builder changed the wrong folder | Path missing in the brief | Full path, and check the main folder |
| "Tests fail", but not because of this builder | Another builder's half work | Own folder; report says whose failure it is |
| Great report, thing does not run | Nobody ran it | "Done when" is a command or something to see |
| It took over your neighbour's changes | `git add -A` | Name the files when committing |
| Everything waits for the lead | Too many builders, reports too long | Fewer builders, 100 words |
| Builder built something bigger than asked | No "not yours", no budget | Both in every brief |
| Work is gone after a restart | It lay in a temporary folder | Commit after each step, inside the project |

## 10. A full example

The made-up game **Raft Hooks** from [../design/worked-example.md](../design/worked-example.md). Casting, coins and upgrades already work. Tonight: chests with figureheads. Three builders.

### The wave file, `docs/waves/figureheads.md`

```markdown
# Wave: figureheads
Goal: after about three minutes a new player opens the first chest, gets a figurehead,
and sees it on the raft at once. The album shows what is still missing.

## Fixed for all
- A chest costs 10 shells. Shells come only from casting. They are never sold.
- Odds: Common 70, Rare 24, Epic 5, Legendary 1 (percent). Legendary for sure at the 60th chest.
- 12 figureheads. Their ids and rarities are in src/shared/Figureheads.luau (written by the lead, do not change).
- Request: OpenChest, no arguments. Answer: { ok, id, rarity, isNew, sureIn } or { ok = false, why }.
- Request: WearFigurehead, argument id. Answer: { ok }.
- Event to all devices: FigureheadChanged (userId as text, id).
- Save: new optional fields `figureheads` (default {}), `worn` (default ""), `chestsSinceLegendary` (default 0).
  An old save must load.

## Who owns what
| Builder | Folder | Files |
|---|---|---|
| CHESTS | ../raft-chests | src/server/Chests.luau (new), src/server/Economy.luau, src/server/Save.luau |
| ALBUM | ../raft-album | src/client/Album.luau (new), src/client/ChestScreen.luau (new), src/client/Hud.luau |
| ART | ../raft-art | src/shared/shapes/ (new), src/client/RaftView.luau |

## For all
Quick and dirty: shortest way that works, no tests written, only `sh tools/types.sh`.
Commit after each step, name the files. No push, no publishing, no Studio.
```

### Brief 1: CHESTS (large model, because of saves and odds)

```markdown
Job: a player with 10 shells sends OpenChest and owns a figurehead that is still there after a rejoin.
Why: the first surprise of the game. If it is lost on rejoin, the player is gone.
Folder: /full/path/raft-chests (branch chests). Read docs/waves/figureheads.md first.

Where: Economy.luau has `spend(player, kind, amount)`; use it for the shells.
Save.luau, table DEFAULTS: add the three fields there. Requests are connected like `Upgrade` in Upgrades.luau.
Default: roll on the server with Random.new(), one roll for the rarity, one for the piece. Tell me if that is wrong.

Must hold: the server checks the shells. Two OpenChest at the same moment cost 20 shells or one is refused.
The counter goes back to 0 after a Legendary. Odds are read from one table, which the album also shows.
Not yours: src/client/**, src/shared/Figureheads.luau.
Done when: `sh tools/types.sh` says "types: ok", and an old save without the new fields loads
(write this ONE test: tests/old_save.luau).
Budget: 70 steps. At the limit: commit, report, stop.
Report, 100 words: DONE / CHECK / LEFT / OTHERS MUST KNOW / NOT TRIED.
```

### Brief 2: ALBUM (middle model)

```markdown
Job: a chest button on the main screen, a short opening, and an album with 12 places.
Why: the player must see within a second what came out, and what is missing.
Folder: /full/path/raft-album (branch album). Read docs/waves/figureheads.md first.

Where: Hud.luau, function `addButton`. Copy the way Upgrades screen opens and closes.
OpenChest is being built by somebody else at this moment. Until then answer yourself with
src/client/FakeChest.luau, which always gives { ok = true, id = "gull", rarity = "Rare", isNew = true, sureIn = 41 }.
One line at the top switches the fake off.

Must hold: works with a thumb on a phone (buttons at least 48 pixels). The odds stand in the album, in percent.
"Legendary for sure in 41 chests" uses `sureIn`. Opening takes 3 seconds at most, a tap skips it.
Not yours: src/server/**, src/client/RaftView.luau.
Done when: `sh tools/types.sh` says "types: ok".
Budget: 60 steps. At the limit: commit, report, stop.
Report, 100 words: DONE / CHECK / LEFT / OTHERS MUST KNOW / NOT TRIED.
```

### Brief 3: ART (middle model)

```markdown
Job: 12 figureheads of simple parts, and the worn one stands at the front of the raft for everybody.
Why: others see it. That is why people open the next chest.
Folder: /full/path/raft-art (branch art). Read docs/waves/figureheads.md first.

Where: RaftView.luau builds the raft; the front is the part named "Bow". Listen to FigureheadChanged there.
One function for each figurehead in src/shared/shapes/<id>.luau, returns a Model, at most 25 parts.
Default: Common one colour, Legendary gold with a glow. Tell me if that is wrong.

Must hold: a player who joins later sees the figureheads of those already there.
Anchored, no collision. Nothing by other people, no known characters.
Not yours: everything else.
Done when: `sh tools/types.sh` says "types: ok" and shapes/ has 12 files.
Budget: 60 steps. If it gets tight: 6 finished ones are better than 12 begun.
Report, 100 words: DONE / CHECK / LEFT / OTHERS MUST KNOW / NOT TRIED.
```

### What happens then

- ART comes back at its limit with 8 of 12 shapes, committed. A **fresh** small agent gets: "Folder raft-art, last commit ..., four are missing: these ids. Copy the form of `gull.luau`. 25 steps." 
- CHESTS reports under "others must know": *a refused chest answers `why = "shells"`*. The lead passes this one line on to ALBUM.
- Joining: CHESTS, then ALBUM (fake switched off), then ART. Type check after each.
- The lead starts the game once. The chest opens, the figurehead stands on the raft, after a rejoin it is **gone from the raft but still in the album**. No builder made a mistake here: nobody had the job "show it when the player comes back". It goes on the mending list under MUST, and the next wave file gets a line for it.
