# saves: keep what players have

For everything that must still be there tomorrow. The code is short; the promises are what counts:

- Nothing is written before the save has been loaded. An outage never turns into an empty save.
- A save that cannot be opened is left alone, and you can tell the player.
- A save with nonsense in it (minus 5 coins) is not written; the last sound one stays.
- Old saves are brought up to date step by step.

## Use it
Server only. Put `src` into ServerScriptService as a folder `saves`.

```lua
local Saves = require(script.Parent.saves.Saves)
local RobloxStore = require(script.Parent.saves.RobloxStore)
local shape = {
	blank = function() return { coins = 0, items = {} } end,
	steps = { function(saved) saved.items = {} end }, -- version 1 had no items
}
local saves = Saves.new({ store = RobloxStore.new("Saves"), shape = shape, wait = task.wait, spawn = task.spawn })

game.Players.PlayerAdded:Connect(function(player) saves:join(player.UserId) end)
game.Players.PlayerRemoving:Connect(function(player) saves:leave(player.UserId) end)
game:BindToClose(function() saves:close() end)
```

To change something: `local saved = saves:get(userId)`, which is `nil` as long as it is loading. Then `saved.coins += 5` and `saves:touch(userId)`. Call `saves:writeAll()` once a minute. A whole server: [starter-place](../starter-place/src/server/Main.server.luau).

## Files

| File | What it is |
|---|---|
| `Saves.luau` | **begin here**: from joining to leaving |
| `Versions.luau` | opens a save however old it is |
| `RobloxStore.luau` | Roblox's data store |
| `MemoryStore.luau` | forgets everything: for Studio and tests |
| `../example.luau`, `../saves.spec.luau` | `lune run saves/example`; the tests |

## Changing what is saved
1. Change `blank`.
2. Add **one** step at the end of `steps` that brings an older save to the new shape.
3. Never change or remove a step that has been live. Somebody who comes back after a year still needs it.

## Before real players come
**One player can be on two servers for a moment**: they leave one and join the next before the first has finished writing. This code waits only for its own server. The later write wins, and with trading that means copied items.

[ProfileStore](https://madstudioroblox.github.io/ProfileStore/) (free, Apache 2.0) locks a save to one server. Use it before you have trading, or things bought with Robux. It takes the place of `Saves.luau` and `RobloxStore.luau`. `Versions.luau` stays: open `profile.Data` with it after the session has started. We have not packed that into a brick yet.

## Traps
- `touch` forgotten: the change is not written.
- Only text, numbers, yes/no and tables of these can be saved. No Vector3, no Instance. `MemoryStore` refuses the same things, so you notice in Studio.
- A table is either a list without gaps or has only text as keys. Player ids as keys: make them text first.
- After a sale for coins, call `writeAll()` at once. Do not wait for the minute.
- **Do not sell for Robux with this brick alone.** `writeAll()` does not tell you whether the write worked. A receipt may be answered with `PurchaseGranted` only when the item **and** the receipt's `PurchaseId` are safely saved; otherwise a player pays and gets nothing, or gets it twice. Use ProfileStore for that.
- Keep the user id in the key. You need it to find and delete somebody's data when they ask for it.
- State `"refused"`: say so on the screen, and let nobody play on as if they were new.
