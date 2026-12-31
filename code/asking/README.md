# asking: the device asks, the server answers

For every button whose answer comes from the server. The player sees at once that the press has counted; the server lets in only what fits, and not too often; and a lost answer locks nothing.

Simple calls in one direction, without an answer: `Remotes.luau` in [game-basics](../game-basics/README.md) is enough.

| File | Side | What it does |
|---|---|---|
| `src/Desk.luau` | server | one entry for all requests: known? right kind? too often? |
| `src/Door.luau` | server | the limit: 12 at once, 6 a second, 12 under way. `Desk` uses it |
| `src/Ask.luau` | device | gives up after 12 seconds, takes a late answer |
| `src/Answer.luau` | device | the button shakes until the answer is there; "Slow connection..." after 3 seconds |
| `src/Stuck.luau` | device | notices when somebody presses again and again for nothing |
| `asking.spec.luau` | | the tests |

## Server
```lua
local Desk = require(game:GetService("ServerScriptService").asking.Desk)
local desk = Desk.new({
	buy = { checks = { function(v) return type(v) == "string" and #v < 20 end }, run = function(player, name)
		return name == "Hat" -- your own rule: may they, can they pay?
	end },
}, { clock = os.clock, warn = warn })
local remote = Instance.new("RemoteFunction")
remote.Name, remote.Parent = "Ask", game:GetService("ReplicatedStorage")
remote.OnServerInvoke = desk.ask
game:GetService("Players").PlayerRemoving:Connect(desk.forget)
```

## Device
```lua
local remote = game:GetService("ReplicatedStorage"):WaitForChild("Ask")
local ask = Ask.new(function(...) return remote:InvokeServer(...) end, { late = function(what, ok, bought) refresh() end })
local answer = Answer.new(function() toast("Slow connection...") end)
button.Activated:Connect(function()
	local stop = answer.wait(button)
	local ok, bought = ask("buy", "Hat")
	stop()
	if not (ok and bought) then answer.no(button) end
end)
```
`Desk` and `Door` go into ServerScriptService, the other three to the device. `Stuck` wants to hear every touch (`UserInputService.InputBegan`); its first lines say what to give it. Send what it finds to your analytics: page and button. That list shows where to mend first.

## Traps
- **Giving up is not "it did not happen".** The server may have sold the hat. Show the new state from `late`, do not ask again by yourself.
- **Limits belong to the server.** A limit on the device is only good manners.
- **A check says the kind, not the right.** What somebody owns and can pay, the server looks up.
- The limit must be above what an honest, fast finger does. If honest players hear "busy", raise it.
- Tested in a terminal. **`Answer` has not been tried in Studio in this form**; look at the shaking on a phone.
