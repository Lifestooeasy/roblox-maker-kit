# random-draws: boxes with honest chances

For eggs, chests, capsules: anything that gives something by chance. The list the player sees and the roll come from the same function, so they cannot differ. With a promise if you like: "a Rare or better within 10".

## Use it
The roll belongs on the server. The file has no Roblox in it, so the page with the chances can use it on the device too: put it into ReplicatedStorage.

```lua
local Draws = require(game.ReplicatedStorage.draws.Draws)
local CHEST = {
	chances = { { id = "Common", percent = 80 }, { id = "Rare", percent = 19.5 }, { id = "Legendary", percent = 0.5 } },
	sure = { id = "Rare", within = 10 },
}
assert(not Draws.problem(CHEST), Draws.problem(CHEST)) -- once, when the server starts

local misses = 8 -- from the player's save
for _, one in Draws.odds(CHEST, misses) do
	print(one.id, Draws.words(one.percent)) -- what the page shows
end
local got, now = Draws.roll(CHEST, misses, Random.new():NextNumber()) -- what the server does
print(got, now) -- save both together
```

## Files

| File | What it is |
|---|---|
| `src/Draws.luau` | everything |
| `example.luau`, `draws.spec.luau` | `lune run random-draws/example`; the tests |

## Traps
- **Order matters**: from the most common to the best. "Rare or better" means everything from Rare to the end of the list.
- Take the price, roll, give and save in one go on the server. Send the device only the result, and let it play the animation afterwards.
- With `sure`, the chances change just before the promise holds. Show `Draws.odds(box, misses)` of this player, not the plain table.
- Save `misses` with the player, one number for each box. Otherwise whoever rejoins starts to count again.
- Can the box be bought with Robux, or with something that is? Then Roblox has rules: show the chances before the sale, and ask PolicyService whether this player may buy it. Read [the guide](../../design/random-rewards.md) first.
