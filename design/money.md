# Money

Players spend when they already enjoy the game. Make the game first.

## Ways to earn

| Kind | What it is | Good for |
|---|---|---|
| [Pass](https://create.roblox.com/docs/production/monetization/passes) | bought once, lasts | 2× coins, extra storage, VIP looks |
| [Developer product](https://create.roblox.com/docs/production/monetization/developer-products) | bought again and again | coins, boosts, revives |
| [Subscription](https://create.roblox.com/docs/production/monetization/subscriptions) | monthly | a club with fixed perks |
| [Private server](https://create.roblox.com/docs/production/monetization/private-servers) | monthly | playing with friends only |

Other routes exist (ads, engagement payouts); see [Monetization](https://create.roblox.com/docs/production/monetization).

## What feels fair

- Paying makes things **quicker, prettier or bigger**, and a free player can still reach the good stuff.
- Sell what people already want after playing: more room, less walking, a look.
- Say exactly what they get.
- No pop-up in the first minutes, and never right under a finger that was about to tap something else.
- Where players compete, be careful: paid strength drives free players away.

## Forbidden or risky

Check today's [monetization rules](https://create.roblox.com/docs/production/monetization) and [Community Standards](https://about.roblox.com/community-standards).

| Do not | Instead |
|---|---|
| fake countdowns, timers that restart, permanent "sales" | real end dates kept on the server |
| "BUY NOW", "LAST CHANCE" | "View", "Open shop" |
| gambling, betting items or Robux | no stakes anywhere |
| purchases that can give nothing | every purchase gives something useful |
| chance for Robux without odds and a region check | see `random-rewards.md` |
| random rewards for watching an ad | fixed rewards |

## Young players

Many players are children. Roblox groups them by age, and a new game starts out open to older players only until it meets further conditions ([Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)).

- Assume a child is reading: plain words, clear prices, no pressure, no guilt.
- Never ask for personal information or send players to outside sites.
- Text written by players must go through [TextService filtering](https://create.roblox.com/docs/reference/engine/classes/TextService).
- Check what each player may see with [PolicyService](https://create.roblox.com/docs/reference/engine/classes/PolicyService).
- Laws (for example in the EU) can be stricter than Roblox. This page is not legal advice.

## Getting purchases right

- Grant developer products only in `ProcessReceipt`, on the server, and say "granted" only after the item is saved.
- The same receipt can arrive again. Granting must happen once: keep its `PurchaseId` in the player's save, together with the item. If the save did not work, answer `NotProcessedYet`; Roblox asks again.
- Buy each thing once yourself before release, and test a player who leaves mid-purchase.
