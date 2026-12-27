# Worked example: Raft Hooks

A made-up game, to show the steps. Numbers come from a small simulation; nobody has played it.

## 1. The idea
**You cast a hook to pull floating junk aboard, so you can improve your gear and fill your raft with rare figureheads.**

- First tap: a crate floats past, one button: **Hook**.
- Loop in seconds: cast, pull, coins. Minutes: upgrades. Days: the figurehead collection.
- Fun alone. Others see your raft and figureheads.
- One-day test: does a tester keep casting after 2 minutes, unasked? Pass: 3 of 5.

## 2. Numbers

| Thing | Rule |
|---|---|
| Coins per catch | `5 + 2 × hook level` |
| Seconds per cast | `4 × 0.96 ^ reel level` |
| Hook upgrade cost | `40 × 1.22 ^ level` |
| Reel upgrade cost | `60 × 1.25 ^ level` |

A simulated player casts without pause and buys whatever pays itself back soonest.

| Minute | Hook level | Reel level | Coins per minute |
|---|---|---|---|
| 1 | 2 | 0 | 135 |
| 5 | 9 | 2 | 374 |
| 10 | 13 | 8 | 645 |
| 30 | 22 | 17 | 1,471 |
| 60 | 27 | 23 | 2,263 |

## 3. What the table tells us
- The first upgrade comes after half a minute. Good.
- Until about minute 30 the wait between upgrades stays under 2 minutes. Good on paper.
- A real player is slower: walks around, looks, stops. Run the simulation again with half the casts.
- After minute 30 growth slows. **Add something new there:** a second sea with better junk.

## 4. Figureheads
Opened with **shells**, which only casting gives and nobody can buy. So they are not paid random items.

| Rarity | Chance |
|---|---|
| Common | 70% |
| Rare | 24% |
| Epic | 5% |
| Legendary | 1%, sure at the 60th chest |

On average a Legendary takes about 45 chests. At one chest every 3 minutes that is over 2 hours of play, so it belongs to the long loop. Duplicates add a star to the one you have; past five stars they turn into paint colours.

## 5. Money
- Pass: a bigger raft with more places to show figureheads.
- Pass: a second look for the raft.
- Product: a sail colour or hook trail, fixed, shown before buying.
- No pass that gives more shells, so chance stays free.

## 6. What must be on the server
Cast timing (no faster than the reel allows), what was caught, coins, upgrades, chest rolls, the counter to the sure one, saves. The device only says "cast".

## 7. Build order
1. Cast and pull, grey blocks. Test the fun.
2. One upgrade, then saves.
3. A guide: arrow to the button, then to the upgrade.
4. Figureheads and the album.
5. Daily gift, then the shop.
6. Publish small, watch where players stop, fix that first.
