# What a player from an ad costs

**Good for:** deciding how much to set aside, and counting what an ad really brought.

## What our small games paid

$5 a day or less, December 2026. **Small samples**: read them as "cents to about a dollar", not as a price.

| Ad | Views | Taps of 100 views | Of 100 taps, played | 1,000 views | A play |
|---|---|---|---|---|---|
| Goal **Plays**, first pictures | 20,282 | 1.6 | 6 | $0.16 | **$0.18** |
| Goal **Plays**, only 18 and older | 3,397 | 1.3 | 18 | $0.29 | **$0.12** |
| Goal **Plays**, eight better pictures, newer version | about 3,000 | 3.8 | about 20 | about $0.70 | **$0.09** |
| Goal **Plays**, another game, six pictures with words | 10,764 | 1.3 | 5 | $0.16 | **$0.24** |
| Goal **Kids and Select** (longer plays) | 15,682 | 1.5 | 8 | $0.94 | **$0.82** |

Spent for all five together: about $23. Plays are Roblox's count. Counted as **players** the two goals came to $0.17 and $0.74 each.

What we read out of it:

- **The same tap rate, five times the price:** the goal "Kids and Select" looks for players who are likely to count and bids more for each view. It also ran at a higher daily budget, so part of the difference may be that.
- To get players and learn from them, use the goal **Plays**. Use the other one only when you need what it counts towards, and your game already holds players ([ads.md](ads.md)).
- **5 to 20 of 100 taps become a play.** The rest is lost on your page or while loading. Doubling that is worth as much as doubling the budget.
- Older players came in more often after a tap, but stayed much shorter. Look at both numbers before you narrow an ad.
- **$5 buys roughly 20 to 50 plays** at these prices. Enough to see whether the first minute works. Too little to compare two late steps of your game, or to say which of eight pictures wins.

## Count players by source

Do not count from the Ads Manager's "plays" alone: it can credit later visits to the ad, and it is late.

1. In the Creator Hub, open your game's analytics, then acquisition. It splits new and daily players by **source**:
   ads, home page recommendations, search, friends, teleports and more.
2. The same numbers can be fetched by script from Roblox's analytics API: daily active users with the breakdown
   `AcquisitionSource`. Look up the current form in Roblox's documentation; it changes.
3. Cost of a player = what that ad spent ÷ players from ads on the days it ran.
4. Wait two days after the ad ends: numbers arrive late.
5. Two ads on the same days share one "ads" line. To tell them apart, run them on different days.

| Source grows | What it tells you |
|---|---|
| Ads | only that you paid |
| Home recommendations | players who play are coming back and staying; this is the one that matters |
| Friends | people bring people: a reason to play together pays off |
| Search | your name and picture are being looked for |

Without ads hardly anybody came to a new game of ours: search brought nobody, friends a few. Plan for that.

Small numbers jump by chance. With twenty players, one is five percent.
