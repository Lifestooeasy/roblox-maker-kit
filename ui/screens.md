# Common screens

A starting layout for the screens most games need. These are **our design proposals**, mostly not tested on players; change them after watching someone play. Sizes are in points (see [phone-first.md](phone-first.md)). Buttons and cards: [components.md](components.md). Timing: [juice.md](juice.md).

Roblox's own advice: [UI and UX design](https://create.roblox.com/docs/production/game-design/ui-ux-design), [cross-platform design](https://create.roblox.com/docs/ui/cross-platform-design).

## During play
- Show only what the player needs **now**. A button that is for one moment appears for that moment.
- Numbers to glance at (coins, time) go along the top; things to press go low, near the thumbs.
- A timer or score that changes often needs a fixed width, so it does not jump about.
- If your game has no walking, you can turn Roblox's thumbstick and jump button off on that screen and use the corners.

## Results, after a round
Top to bottom: outcome ("Cleared!") · one big number · what changed (new record, rank) · rewards · buttons.

1. Banner pops in.
2. The number counts up.
3. The change shows with a sign ("+120").
4. Rewards fly in.
5. "Again" or "Next" is the biggest button and can be tapped at any time.

A loss uses the same layout in a calmer colour, and still shows something gained or how close it was.

## Shop
- Tabs only if there is more than one screenful. Best item first and larger.
- Each card: picture, name, price. The price is the button.
- Four states that look different: can buy, cannot afford ("40 more"), owned, equipped.
- Never put a Robux button where a coin button just was.

## Collection
- A grid of all items, with silhouettes for missing ones and "23 / 60" at the top.
- Filters only when the grid is long.

## Leaderboard
- Rows: rank, avatar, name (cut with "…"), value on the right. About 7 rows visible.
- The player's own row is always visible, pinned at the bottom.
- Tabs: Friends and Global. Put Friends first if the player has friends there.
- Top three: a medal **and** the number, so it does not rest on colour.
- Own row can show the gap to the next one ("84 to #12").
- While loading, show empty rows; with no data, say so.
- Ordered data stores do not reset by themselves: a weekly board is a store with the week in its name.

## Missions
- About three at a time: what to do, a bar, the reward, "Claim".
- Finished ones move to the top. A dot on the menu button says there is something to claim.

## Season track
- A row that scrolls sideways, opened at the player's level, with the next few rewards in sight.
- Say when the season ends.

## Waiting for other players
- Show that the search runs (time counting up) and a Cancel button.
- If nobody comes, offer a bot or solo play instead of waiting for ever. A new game has few players.
- In turn-based play, show whose turn it is in more than colour: a name, an arrow, a bigger frame.

## Numbers
| Value | Show |
|---|---|
| under 1,000 | as is |
| up to 999,999 | 12,480 |
| from a million | 1.25M, 12.5M, 125M, then B, T |
| a change | with a sign: +0.4, -0.4 |
| a time | m:ss, the fraction smaller |

Round **down**, so nobody sees more than they have. Use one format function everywhere.

## Touching the game itself
A finger hides what is under it. For aiming or placing, show the preview **above** the finger (or let the player drag anywhere and move the aim relative to the start), and give a way to cancel before letting go.
