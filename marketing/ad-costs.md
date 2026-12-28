# What a player from an ad costs

**Good for:** deciding how much to set aside, and counting what an ad really brought.

## What one of our games paid

One small new game, a few days, a few dollars. **A very small sample**: read it as "cents to about a dollar", not as a price.

| Ad goal | Players | A player cost about |
|---|---|---|
| Plays (all plays) | 24 | **$0.17** |
| Kids and Select (longer plays) | 20 | **$0.74** |

Both numbers are measured: money spent, divided by the players Roblox counted as coming from ads. Another game,
another picture, other ages or another week can easily give several times more or less.

So:

- To get players and learn from them, use the goal **Plays**.
- Use the Kids and Select goal only when you need what it counts towards, and your game already holds players
  ([ads.md](ads.md)). At the price above, 100 players would be about $74, if it stayed the same, which it may not.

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

Small numbers jump by chance. With twenty players, one is five percent.
