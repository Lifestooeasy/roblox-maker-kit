# Quick and dirty first, one clean-up at the end

**Good for:** a new game, or a big change to a game, where you do not yet know what is fun. Half of what you build will be changed or thrown away. So do not polish it, and do not test it to death, before you have played it.

**Not good for:** a small change to a live game that already works. There, make the change, test it, done.

## The method on one page

| Step | Who | What happens | What does not happen |
|---|---|---|---|
| 1. Decide | You and the lead | One page: what the game is after this wave. Numbers and names that several builders share are fixed now | No long design papers |
| 2. Split | Lead | Small jobs. Each has its own files and its own folder ([dispatching.md](dispatching.md)) | No two builders in one file |
| 3. Build | Builders | The shortest way that works for a new player. Commit after each step | No tests written, none run. Only the type check |
| 4. Look | Lead | Every few minutes: who is done, who is stuck, who has drifted | No reading of every line |
| 5. Join | Lead | Bring in one folder after the other. Type check after each. Start the game once | No mending of small things: write them on the mending list |
| 6. Test | One runner | The **whole** test run, once. Output goes into a file | No guessing from half a run |
| 7. Review | Fresh agent | Somebody who built nothing reads the change and looks for real faults | No taste, no style |
| 8. Walk | You or an agent | Play the real game from the first second, as a new player, on a phone screen | No "it should work" |
| 9. Mend | Fresh agents | One list with everything from 5 to 8, sorted. Mend what stands in the way of the goal | No repairs of hidden or old things |
| 10. Publish | You say yes | Whole run green, old saves load, then publish | Nothing public before that |

"Lead" is the chat you talk to. "Builders" are the agents it starts.

## Rules for builders in this phase

1. **Read little.** The top of a file, then search. Not whole files "to understand the project".
2. **Shortest way that works** for somebody who plays for the first time.
3. **Hide old things, do not rebuild them.** One switch that turns an old screen off is enough for today. Delete it when you are sure.
4. **No tests, no measurements, no pictures**, unless the job says so. The type check must be clean.
5. **Commit after every step.** A builder that runs out in the middle has then lost nothing.
6. **Stop at the budget** and report: what works, what is left, what others must know.

The type check is the one test that pays from the first minute: it takes seconds and finds wrong names and missing fields. For Luau that is `luau-lsp analyze` or the check in your editor. See [../tools](../tools).

## What is never left to the end

These four break things you cannot repair later. They are done properly in step 3, even in the dirtiest wave.

| Thing | Why it cannot wait | The least you do |
|---|---|---|
| **Old saves load** | A player who loses progress does not come back | New fields are optional and have a default. Keep a copy of a real old save (without the player's name or id) and load it in a test |
| **Money** | A purchase that gives nothing, or gives twice, costs trust and refunds | Each purchase gives what the text says, once, also after a lost connection |
| **Server rules** | Anything the player's device decides, a cheater decides | The server checks price, amount and right. See [../design/security.md](../design/security.md) |
| **Nothing public before the whole run is green** | You cannot un-publish a bad first evening | Publishing is its own step, with your yes |

If your game shows odds, they belong here too: what is shown must be what is drawn.

## The mending list

One file. Everybody writes into it, nobody mends from it until step 9. For the made-up game [Raft Hooks](../design/worked-example.md):

```
MUST (breaks the goal, saves, money, server)
- The worn figurehead is gone from the raft after a rejoin. Seen twice. (chests)
SHOULD (a new player stumbles)
- On a small phone the album's close button lies outside the screen. (screens)
LATER (nobody will notice this week)
- The rope of the hook is a little too thick. (art)
```

- Ask of each line: **can a player still reach this?** If not, delete the line. The same goes for old tests: a test of a screen that no longer exists is moved away, not repaired.
- If a test is red, ask first: is the **game** wrong, or does the test know an old number? Only the first one is a real find.
- One cause often explains twenty red lines. Look in the shared helpers first.
- Two passes of mending are normal. If the third pass brings new faults instead of fewer, stop and think: the design of that part is wrong, or the job is too big for one agent.
- Never make a check weaker only to have it green.

## What it really saves (honest numbers)

Measured in one of our games: about 240 builders over three days, most of them on a large model. Tokens are weighted by price: reading again is cheap for each token, writing is dear.

| What | Share |
|---|---|
| Builders' cost: **reading again** what they already carry in the chat | **64 %** |
| Builders' cost: storing new things | 21 % |
| Builders' cost: writing | 15 % |
| Tests: share of builders' **time** | 21 % |
| Tests: share of the **cost** | 5 % |
| The dearest 20 of 240 builders | 42 % of the cost |

What follows from that:

- **Leaving out tests saves time, but hardly any money.** About a fifth of the hours, about a twentieth of the cost.
- **The money is saved by small, fresh agents that read little.** Every step an agent takes sends everything it carries once more. A builder that carries 400,000 tokens pays for them again with each small edit.
- **And by not mending what is thrown away.** This we have seen often, but not measured.
- "Far cheaper as a whole" is **our experience, not a measurement**. We have not built the same game twice, once each way.
- The kinds of work were guessed from the commands the agents ran, so take the shares as "about".

## Traps

- **The bill at the end is real.** After one wave without tests, several menders used up their whole budget on about ten test files each. What helped: throw away the tests of hidden screens first, then read only the failing lines, then look for the shared cause.
- **"Dirty" is not "careless with others".** A builder who changes a shared name without saying so costs everybody an hour.
- **Too many waves without a clean-up.** Do steps 6 to 9 after every wave, at the latest before the next publish. Two waves of dirt on top of each other are hard to take apart.
- **The lead starts building.** Then nobody looks, and the lead's chat, the longest of all, grows dearest.
- **Playing comes too late.** Play after step 5, even if it is ugly. An hour of playing often strikes half the mending list.

Next: [dispatching.md](dispatching.md) for how to split and brief, [testing-and-review.md](testing-and-review.md) for steps 6 to 8.
