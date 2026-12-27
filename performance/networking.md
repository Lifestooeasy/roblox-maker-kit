# Networking

Send **what happened**, not what it looks like. Send it **when it changes**, not every frame.

## What to send how often
| What | How | How often |
|---|---|---|
| Money, level, what is owned | attribute, or `RemoteEvent` | on change |
| A player pressed or bought something | `RemoteEvent`, client to server | once per action |
| "Door opens", "round starts" | `RemoteEvent` with the fact; each client animates | on change |
| Positions of many moving things | `UnreliableRemoteEvent`, or send start, goal and start time | 10 to 20 a second (rule of thumb), only to those nearby |
| Leaderboards | `RemoteEvent` or values | every 30 to 60 seconds (rule of thumb) |
| Tweens, particles, camera, sound | nothing: do it on the client | never |

A tween run on the server is replicated every frame and looks jerky. Run it on the clients.

## Limits of remotes
| Limit | Value | Source |
|---|---|---|
| Client to server, per client | about 500 a second, one pool for all `RemoteEvent`s and another for all `UnreliableRemoteEvent`s | [UnreliableRemoteEvent](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent) |
| Payload of an unreliable event | over 1,000 bytes is dropped | same page |
| Over the rate | reliable: delayed; unreliable: thrown away | [remote events](https://create.roblox.com/docs/scripting/events/remote) |
| Order | reliable keeps order; unreliable does not | same page |

Treat 500 as a ceiling, not a target. A normal game needs a few a second.

## Never trust the client
Check type, range, distance, permission and NaN, and limit how often each player may ask.

```lua
local last = {}
remote.OnServerEvent:Connect(function(player, itemId)
	local now = os.clock()
	if now - (last[player] or 0) < 0.2 then
		return
	end
	last[player] = now
	if type(itemId) ~= "string" or not SHOP[itemId] then
		return
	end
	-- the server takes price and money from its own data, never from the client
end)
game:GetService("Players").PlayerRemoving:Connect(function(player)
	last[player] = nil
end)
```

- Unreliable messages: add a sequence number or time, and ignore older ones.
- Avoid `InvokeClient`: a client that never answers leaves your server script waiting.
- Large data (a whole map): send it in pieces over several frames, or better, send the facts it is made from.
- Shift+F3 shows network numbers in a running game.
