# Saving cost

**Good for:** getting more game out of the same plan or the same money.

## The one thing to understand

An agent does not remember. With **every step** the whole chat so far is sent again: rules, files it read, output of commands. That part is cheap for each token (it comes from a cache), but it is huge and it comes again and again.

> cost of a chat ≈ how much it carries × how many steps it takes

In one of our games, reading again what was already carried made up **64 % of what the builders cost**. Steps taken while carrying more than 400,000 tokens made up 74 %. The dearest 20 of 240 builders took 42 %.

So the order of what helps:

1. Fewer steps, smaller chats, fresh agents
2. Read less, print less
3. The right size of model
4. Everything else

## 1. Small, fresh agents

| Do | Why |
|---|---|
| `/clear` when you start something new | The old topic is paid for with every step of the new one |
| One job, one area for each builder | Our dearest builders had several areas and ran for hours |
| Change the builder early | At 200,000 tokens at the latest. Measured: a step then cost about a third of what it did without a limit ([savings.md](savings.md)). For small jobs stop far earlier: 100,000 to 150,000 |
| A small repair goes to a new small agent | Not back to the one that carries half the project |
| Do not start an agent for two lines | Each one loads its rules and tools first. In another project of ours that was 50,000 to 68,000 tokens before the first file |
| Several things in one step | "Read these four files at once" is one step, not four |
| Do not ask "are you ready?" | Each question costs one full reading of the lead's chat. You are told when it is done |
| Avoid long pauses in a big chat | The cache runs out, and everything is stored anew at a higher price. How long it lasts: [prompt caching](https://code.claude.com/docs/en/prompt-caching) |

A good note makes a change of agent cheap: [memory-and-handoff.md](memory-and-handoff.md).

## 2. A map instead of reading

In our measurement **71 % of the code files a builder opened were never changed by it**. It was looking for its way. Write the way down once.

One page for each area, for example `docs/maps/shop.md`:

```markdown
# Map: shop
Starts at: src/server/Shop.luau, function `buy(player, id)`
Called by: request "Buy" (src/server/Requests.luau), the pass check at joining
Prices: src/shared/Prices.luau. The only place.
Screen: src/client/ShopScreen.luau, built by `row(item)`
Saved in: profile.owned (list of ids)
Tests: tests/shop.luau
Traps:
- A purchase can be reported twice. `granted` keeps the ids. Do not remove it.
- `row` runs again at each change. No connections inside.
```

- Write it when the first builder in an area is done: it knows the way now.
- Name the map in the brief. Aim: the first change comes within a few steps.
- One line at the top of every file ("what this is, who calls it") does half the work of a map.
- A wrong map is worse than none. Whoever changes the area changes the map.
- You can hand over the very lines instead: `pack.mjs` in [../tools/agent-hooks](../tools/agent-hooks) puts files or parts of files into one text.

## 3. Short outputs

13 % of the answers our builders got back brought 47 % of all the text. Those are the ones to cut.

| Instead of | Better |
|---|---|
| The whole test run in the chat | Into a file, then only the failing lines: `... > run.txt 2>&1; grep FAIL run.txt \| cut -c1-200 \| head -30` |
| Whole file | Search first, then 40 lines around the hit |
| Large screenshots, one after the other | One small sheet with several, and only if the picture decides something |
| "Tell me everything you did" | "Report in 80 words" |
| Long `CLAUDE.md` | Under 200 lines ([the docs](https://code.claude.com/docs/en/costs) say so too). What is needed now and then goes into a skill: [templates/skill/SKILL.md](templates/skill/SKILL.md) |
| Tools and connections you do not use | Switch them off with `/mcp`. `/context` shows what fills the chat |

One trap: `command | tail` shows the end, but also hides whether the command failed. Write into a file first, then look.

## 4. Which size of model for what

Names change every few months. Think in three sizes; today that is Opus, Sonnet and Haiku at Anthropic. Prices: [claude.com/pricing](https://claude.com/pricing). See and change with `/model`.

| Job | Size | Why |
|---|---|---|
| New design, saves, money, server rules, a fault nobody finds | Large | A mistake here is dear or stays unseen |
| Review with fresh eyes | Large | In our trials smaller reviewers missed the worst faults |
| Writing briefs, joining, deciding | Large (the lead) | Little text, much weight |
| Building by a clear brief: a screen, shapes, a list of products | Middle | The thinking is done |
| Mending tests whose cause is known, moving, renaming | Middle | A check says at once if it is right |
| Searching, counting, running tests and reporting only failures | Small | Little can go wrong |

- **Rule of thumb: the smaller model may do whatever a check catches.** Where a mistake would go unnoticed, take the large one.
- A small model that needs three times as many steps is not cheaper. Compare finished jobs, not prices.
- **Name the model in every dispatch.** If you do not, the builder usually gets the lead's.
- `/effort` sets how long the model thinks. Try a lower setting for routine work. In our one comparison it did not make the whole job cheaper, so measure.

We did not follow this well ourselves: 98 % of our cost was the large model. So we cannot tell you a measured saving for this table.

## 5. Models on your own computer

They cost nothing for each call, but they cost hours of your time, a strong computer, and care. **Not needed for your first game.**

From trials in another project of ours, on a strong laptop (good models took about 20 GB of memory):

| Good enough | Not good enough |
|---|---|
| Copy a sentence out of a text word for word (a script checks it) | Saying whether something is good. In a fair test it called 10 of 10 planted faults "fine" |
| Answer one short, narrow question | Writing freely: 1 to 3 of 12 texts were usable |
| Pick one of a few given answers, code does the rest: 12 of 12 | Working as an agent with many files: one ran 35 minutes without a single change |
| Small mechanical edits, if somebody reads the difference | "I have done it": some reports of success were made up |

For a Roblox game that means: item names and tags from a fixed list, sorting feedback, first drafts you throw half of away. Check the licence of a model before you use it for something you sell.

## 6. Leave out what you throw away

- Build first, test the whole at the end: [quick-and-dirty.md](quick-and-dirty.md). In between only the tests of what changed: [../tools/fast-tests](../tools/fast-tests/README.md).
- Do not repair what no player can reach any more.
- Two passes of mending, then stop and think.
- Do not research for an hour what you can try in ten minutes.
- Do not let an agent build a tool that already exists. Look into [../tools](../tools) and [../code](../code) first.

## 7. How to measure

Without numbers you save in the wrong place. We thought tests were the dear part. They were 5 %.

1. **Now and then:** `/usage` shows the session, and on a plan what took how much of it (agents, skills, connections). `/context` shows what fills the chat.
2. **Once a week:** [../tools/agent-cost](../tools/agent-cost/README.md) reads the logs that Claude Code keeps on your computer: cost split into *read again / stored / written*, how much was carried, the dearest chats.
3. **Weigh the tokens by price.** Reading from the cache is much cheaper than fresh input, writing much dearer. The tool does it; compare its factors with today's price page.
4. **Look at the dearest five** and ask: what did it carry, and why?
5. **Change one thing**, measure again on a similar job.

Those logs hold everything you said and everything the agent read. Do not publish them.

## Checklist before each wave

- [ ] New topic, new chat?
- [ ] Each builder: one area, a map or the exact lines, a budget, a model
- [ ] Outputs go into files, only failures into the chat
- [ ] Nobody repairs what is hidden
- [ ] Reports of at most 100 words
