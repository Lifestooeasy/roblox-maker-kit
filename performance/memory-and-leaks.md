# Memory and leaks

A leak is memory that is never given back. The game is fine at first, then slower, then it crashes, first on phones.

## Where leaks come from
| Cause | Mend |
|---|---|
| A connection on `RunService`, a service or a long-lived object, made again and again | keep it, `:Disconnect()` it when its owner goes |
| A table keyed by player that keeps entries | set `t[player] = nil` in `Players.PlayerRemoving` |
| Characters and players that stay after leaving | set `Workspace.PlayerCharacterDestroyBehavior` to `Enabled` |
| `Parent = nil` used as delete | `:Destroy()`, and drop your variables too |
| A `while true` loop per object | one loop over a list; end it when the object goes |
| Clones piling up (effects, popups) | destroy after use, or reuse from a small pool |
| A cache with no end (one entry per name, size, colour) | cap it, or clear it when the area closes |

## One habit that prevents most of them
Whatever creates things also keeps the list of how to undo them.

```lua
local function newBin()
	local items = {}
	return {
		add = function(item)
			table.insert(items, item)
			return item
		end,
		empty = function()
			for _, item in items do
				if typeof(item) == "RBXScriptConnection" then
					item:Disconnect()
				elseif typeof(item) == "Instance" then
					item:Destroy()
				else
					item() -- a function that cleans up
				end
			end
			table.clear(items)
		end,
	}
end
```

## Asset memory
- Upload each mesh, picture and sound **once** and reuse the id. Copies under new ids cost memory and draw calls.
- Smaller textures: see [budgets.md](budgets.md).
- Keep `ReplicatedStorage` small: everything in it goes to every client.
- Preload only what the first screen needs.

## How to find a leak
1. Press F9, open Memory. Write down `LuaHeap`, `InstanceCount`, `PlaceScriptMemory`, `GraphicsMeshParts`, `GraphicsTexture`, `Sounds`.
2. Do one round of the game (join an area, leave it) **ten times**.
3. Wait a minute and read again. What grew each round and never fell is your leak.
4. On a server, also watch memory over hours in the [performance dashboard](https://create.roblox.com/docs/performance-optimization/monitor).

Roblox's list of common leaks: https://create.roblox.com/docs/performance-optimization/improve
