# Architecture: who decides what

A Roblox game runs on the **server** (Roblox's machine) and on each player's **device**. Players can change anything on their own device.

**The one rule: the server owns everything. The device only asks.**

| Device | Server |
|---|---|
| input, camera, screens, effects, sound | coins, items, stats, odds, prices, timers |
| "I want to buy upgrade 3" | checks, takes coins, gives it, saves |

Never send "give me 500 coins". Send what the player did, and let the server work out what it is worth.

For movement and physics, look at Roblox's [Server Authority](https://create.roblox.com/docs/projects/server-authority) before writing your own anti-cheat.

## A tidy layout

| Place | Holds |
|---|---|
| ServerScriptService | services: data, economy, shop, match |
| ReplicatedStorage | shared rules and config, remotes. Players can read all of it |
| ServerStorage | things players must not see |
| StarterPlayerScripts | screen and input code |

- Keep the rules (costs, odds, rewards) as plain functions with no Roblox calls. Then you can test and simulate them.
- One place for one job: one way to change coins, one way to grant a reward.
- Add content as data (a table row), not as another `if`.

## Saves

- Use [data stores](https://create.roblox.com/docs/cloud-services/data-stores), ideally through a well-known library with session locking such as [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore).
- Give the save a **version number**. Each change to its shape is one small step from version N to N+1. No gaps.
- Keep copies of old saves as tests.
- A published step cannot be taken back. After a new save version, restart old servers: they do not know the new shape.
- If loading fails, never save an empty profile over it.
- Put the user id in every key, and set up Roblox's deletion templates for personal data.

## Traps

- A table with number keys such as user ids can arrive on the other side with different keys. Send string keys: `tostring(userId)`.
- A service that is loaded but never started makes no remotes, and the client waits for ever.
- `pcall` around a `require` hides the error. Print it.
- Join your parts often and test the whole game, not only the pieces.
