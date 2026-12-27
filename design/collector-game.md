# Building a collector game, in what order

A collector game: earn → open an egg (or box) → get a creature → it helps you earn → want the rarer one. This is our suggested order for a first one. It is an opinion from building them, not a measured result. Money and odds: `random-rewards.md`, `economy.md`.

Each step ends with something you can play. Do not start the next until it works.

| # | Build | Done when |
|---|---|---|
| 1 | **One way to earn** (tap, collect, run) and a counter | ten seconds in, a new player has earned something |
| 2 | **Saving** | publish, play, leave, rejoin: the number is still there |
| 3 | **One egg, five creatures**, plain blocks as models | the server rolls, the odds are on screen |
| 4 | **Creatures do something**: follow you and raise earnings | a better pull is felt at once |
| 5 | **Inventory and collection book** | duplicates have a use; empty slots show what is missing |
| 6 | **A second egg and a second area** with a price | there is a next goal after the first ten minutes |
| 7 | **A long reset** ("rebirth"): start over, keep a bonus | the game still has a goal on day three |
| 8 | Daily reward, quests, codes | a reason to come back |
| 9 | Shop: passes and products | buying works and survives a rejoin |
| 10 | Trading, fighting, raiding | only once people play; these are the hardest to make safe |

Real models come when steps 1–5 are fun with blocks. Making 50 creatures for a loop nobody likes is the expensive mistake.

## Decide on day one
- **The server owns** coins, creatures and rolls. The device only asks (`security.md`, `architecture.md`).
- **Each creature is a row in a table** (name, rarity, power, model). New creature = new row, no new code.
- **Each creature you own has its own id**, so two of the same can be told apart later.
- **All tuning numbers in one file.**
- **A version number in the saved data**, so you can change its shape later.

## Traps
- Test with a fresh account too: your own save, and your own passes, hide what a new player meets.
- A "luck" boost, a key or a reroll bought with Robux may count as paid chance. Read the rules in `random-rewards.md` before you sell one.
- Many followers on screen are slow on phones: show only a few, and simpler ones far away (`../performance/`).
