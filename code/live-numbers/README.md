# live-numbers: change the game while it runs

For prices, rewards and switches ("event on"). You change them on the Creator Hub under [Configs](https://create.roblox.com/docs/production/configs), without publishing the game again. Every number has a range, so three zeros too many do nothing.

## Use it
Server only. Put `src` into ServerScriptService as a folder `live`.

```lua
local Live = require(script.Parent.live.Live)
local FromConfigs = require(script.Parent.live.FromConfigs)
local live = Live.new({
	["coins.press"] = { value = 1, least = 1, most = 100 },
	["event.on"] = { value = false },
}, FromConfigs)

task.spawn(function()
	while true do
		live:refresh() -- returns the keys that have changed
		task.wait(60)
	end
end)
print(live:get("coins.press"))
```

## Files

| File | What it is |
|---|---|
| `src/Live.luau` | **begin here**: the table of numbers, ranges, what happens in an outage |
| `src/FromConfigs.luau` | asks Roblox (ConfigService) |
| `example.luau`, `live.spec.luau` | `lune run live-numbers/example`; the tests |

## Traps
- The key on the Creator Hub must be the same, letter for letter. A key that is missing there is no error: the default stands.
- Ask with `live:get` each time you need a number. A copy in a variable stays old.
- Devices cannot read configs. Send them what they must show, for example as an attribute.
- A price must be read once per sale: what is shown and what is taken must be the same number.
- Chances of a box: what you show and what you roll must change in the same moment, so read both from the same place.
