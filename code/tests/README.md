# tests: play your game in a terminal

For finding mistakes in seconds instead of minutes. `roblox.luau` is a small stand-in for Roblox: players, remotes, waiting, a data store, outages. It runs in [Lune](https://lune-org.github.io/docs), without Studio.

```
lune run tests/run            # from the folder above: every file that ends in .spec.luau
lune run tests/run saves      # only those with this word in their path
```

## A test

```lua
local T = require("../tests/harness")
local Roblox = require("../tests/roblox")

T.it("a press gives a coin", function()
	local world = Roblox.open("build/place.rbxl") -- made by `rojo build`
	world.start()
	local player = world.join("Ana", 1)
	world.step(1) -- a second goes by, at once
	world.press(player.PlayerGui.Main.View.Body.Press)
	world.step(1)
	T.eq(player:GetAttribute("Coins"), 1)
	T.eq(world.errors[1], nil)
end)
return T.finish
```

## Files

| File | What it is |
|---|---|
| `harness.luau` | `T.it`, `T.eq`, `T.ok`, `T.near`, `T.breaks` |
| `roblox.luau` | the stand-in; its first lines say what it can do |
| `run.luau` | finds and runs the specs |
| `readmes.spec.luau` | runs the example in the README of each brick |

Worth copying: `world.down = true` (an outage), `world.configs` (live values), `world.studio = false` (a live server), `world.screen` (another device). See [the test of the starter](../starter-place/test.luau).

## Traps
- **Passed does not mean it looks right.** Nothing is drawn or laid out, and there are no physics. That you check in Studio.
- It does not hide from the device what only the server may see. A script that reads ServerStorage on the device works here and fails in Roblox.
- One player at a time.
- Break something on purpose and see the test fail. A test that has never failed proves little.
- Whole numbers above 2.1 billion in an attribute come back wrong here. In Roblox they do not.
- Read files with `fs.readFile` before `world.spawn`, not inside it, or the thread stops there.
- A folder with a `default.project.json` is left out by `run.luau`: it brings its own test, like `starter-place/test.luau`.
