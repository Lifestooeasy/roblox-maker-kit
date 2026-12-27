# Reveals: eggs, crates, rolls

An opening is a tiny story: waiting, a hint, the answer. Make the common ones quick and the rare ones an event.

## Rules that work

1. Each rarity has its own **colour, sound and length**.
2. These come **before the name**. The player should feel "this is a big one" before reading what it is.
3. Common is over at once. Players open commons hundreds of times.
4. A tap speeds it up. A first-time Legendary or better may ignore the tap (our design choice).
5. Show big odds as **"1 in N"** (we start at about 1 in 50).
6. Tell the whole server only about rare things. If everything is announced, nothing is.
7. Opening several: run the small ones as a quick row, give the best one its own show, and show the best last.

## How long

From the tap to the result. A guess to start from, **not measured** against player behaviour.

| Seconds | Common | Rare | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| Crate with a rolling row | 2 | 4 | 5 | 6 | 8 |
| Egg that cracks in steps | 1 | 3 | 4 | 5 | 6 |

## Two shapes

**Rolling row** (crate): box drops and opens, a row of pictures runs past a mark, slows, stops, the prize is shown in use (worn, placed, riding).

- A tick each time a picture passes the mark, at most about 18 a second.
- At the stop, one sound step higher for each rarity.
- Load all pictures before the roll starts, so nothing pops in late.

**Climbing egg**: the egg shakes and cracks in Common colour, then climbs to Rare, Epic and so on in even steps, and bursts right after the last step. Do not pause on a lower step: a pause looks like the end. From Epic on you can darken the sky and add stars. Set the lighting back afterwards.

## What other games tell before the name

Sol's RNG gives each high tier its own sign, such as a star shape, a screen flash or its own music ([list of auras](https://www.propelrc.com/all-auras-in-sols-rng/)). It writes odds as "1 in N" and tells the server about the rarest ([tier list](https://allthings.how/sols-rng-aura-tier-list-every-rarity-and-drop-rate-ranked/)). Players can skip openings below a rarity they choose ([auto roll and quick roll](https://allthings.how/sol-s-rng-how-to-get-auto-roll-and-quick-roll-in-roblox/)). We found no reliable figures for how many seconds popular games take.

## Honest odds

- **Decide the prize on the server first, and save it.** The animation only shows it. If the player leaves mid-show, they still have it.
- **No fake near misses.** In a rolling row, pick the neighbours with the real odds too. Do not place a Mythic next to the stop just to tease.
- **Paid random items need the real numbers shown before buying**, also when the player buys with coins that were bought with Robux. Boosted luck must change the numbers shown. Read the current text: [paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items).
- Some players may not use paid random items at all. Ask [`PolicyService`](https://create.roblox.com/docs/reference/engine/classes/PolicyService) on the server (`GetPolicyInfoForPlayerAsync`, inside `pcall`) and block them when `ArePaidRandomItemsRestricted` is true. If the call fails, treat the player as restricted.

"1 in N" for one item, when all items of a rarity share its chance:

```lua
local function oneIn(rarityPercent: number, itemsInRarity: number): number
	return math.floor(100 / rarityPercent * itemsInRarity + 0.5)
end
```

## Traps

- A long show for a common prize.
- A sound or colour that lies (rare fanfare, common prize).
- Server message sent before the player's own show has ended. It spoils the surprise.
- Camera or lighting left changed after a skip.
