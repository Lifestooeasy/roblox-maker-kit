# Random rewards

Eggs, crates, rolls, wheels. They make surprise. They can also make players feel cheated, and Roblox and several countries have rules about them.

## Odds

- Give each rarity a weight; the chance is the weight divided by the total.
- Show it as a percent, all adding up to 100 %. "1 in 100" may stand beside "1%", never in its place. For paid ones, show it before buying ([the rules](#paid-random-items-the-rules)).
- **Averages hide bad luck.** At 1% with no help, the average is 100 tries, half of players have it by 70, and 1 in 10 still needs more than about 230.

## "Sure by the latest" (pity)

Count tries without the rare thing. At a fixed number, give it for sure, then start again.

With a 1% chance and sure at 60 (from our own simulation):

| | Value |
|---|---|
| Average tries to get one | about 45 |
| Players who only get it at try 60 | about 55% |

So the real rate is about 1 in 45, not 1 in 100. Check the math: the average is `(1 - (1-p)^N) / p`.

- Show the counter: "sure in 12".
- Never reset the counter when an event ends.

## Duplicates

A duplicate must still be worth something: a star on the one you own, or a second currency that buys a chosen item. Decide this before release, and decide what happens when everything is at maximum.

## Make the opening good

- Rarer = its own colour, sound and a longer moment.
- Common ones are over at once; let players skip.
- Announce only rare finds to the server.
- The result is decided on the server first; the animation only shows it. Do not stage fake near misses.

## Paid random items: the rules

**Read today's page before you build: [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items).** As we read it in December 2026:

| Rule | Meaning |
|---|---|
| "Paid" includes indirect | Robux, or a currency that Robux can buy. Luck boosts, pity systems, paid shop refreshes and chains ending in a random thing count too |
| Show odds before buying | Every possible result with exact numbers adding to 100%, updated when boosts or pity change them |
| Every result has value | A purchase may never give nothing useful |
| Check the player | `PolicyService:GetPolicyInfoForPlayerAsync()`; if `ArePaidRandomItemsRestricted`, do not let them buy chance: sell the item directly, give a free way, or hide it |
| Trading | For restricted players, no trading of paid items |
| Not paid | A random reward for play that cost nothing needs no odds shown |

Traps:

- A speed pass or extra slot that gives **more random draws** may count. The [content rating questionnaire](https://create.roblox.com/docs/production/promotion/content-ratings) asks about it.
- A gift can reach a player who may not buy it: check the receiver too.
- If the policy check fails, treat the player as restricted.
- Paid random items can raise the age rating in some regions.

**The easiest path for a first game:** random rewards only from a currency that cannot be bought, and no paid luck. Then sell fixed things.
