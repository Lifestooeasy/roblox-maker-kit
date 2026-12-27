# Smart loading

## The rule: server sends facts, the device draws
The server says "player 3 owns a red house with two floors and a garden". Each device turns that into parts, as many and as fine as it can carry. The server keeps what matters for the rules (where floors and walls are, who owns what). Looks, animation, particles and sound belong on the client.

## Streaming or your own loader?
[Instance streaming](https://create.roblox.com/docs/workspace/streaming) sends the parts of `Workspace` near the player and lets go of far ones. Roblox calls turning it on the biggest fix for client memory.

| Your world | Use |
|---|---|
| Built by hand in Studio, larger than one screen | **Streaming** (on by default in new places) |
| Built by script on each device from a few facts | **Your own loader**: client-made instances are never streamed out |
| Both | Streaming for the hand-built map, your loader for what is built from facts |
| Tiny arena, everything always in view | Either; streaming gains little |

### Using streaming
- `StreamingMinRadius` 64 and `StreamingTargetRadius` 1024 are the defaults. Lower the target on big dense maps.
- Set `ModelStreamingBehavior = Improved` and `StreamOutBehavior = Opportunistic` (both recommended by Roblox).
- A client script must not assume a part is there. Use `WaitForChild`, and expect it to leave again.
- Group things that only work together in an `Atomic` model. Use `Persistent` sparingly.
- Changes made only on the client can be lost when a part streams out and in.
- Before teleporting far, call `Player:RequestStreamAroundAsync`.

Turning streaming on late in a project breaks scripts that search the whole map at start. Turn it on early.

## Your own loader
Ready to paste: [code/](code/README.md). Its five habits:

1. **Know everything, draw little.** Keep a small record per thing: where, what kind.
2. **Two levels** and nothing, chosen by distance, with a gap so that borders do not flicker.
3. **A budget.** Nearest first. When full detail does not fit, show the far version.
4. **One change a frame.** A hundred new models in one frame freeze the picture.
5. **Make each shape once, then clone.** Keep the template, destroy the copies you do not need.

## The join: a loading screen
- Put the script in `ReplicatedFirst`, show your own screen, then call `RemoveDefaultLoadingScreen()` ([guide](https://create.roblox.com/docs/players/loading-screens)).
- Preload only what the first screen needs: its pictures, main menu pictures, the spawn area. Loading everything first is [called bad practice](https://create.roblox.com/docs/performance-optimization/improve). Offer "Skip" if it can take long.
- To see what makes joining heavy: Studio Settings > Network > Print Join Size Breakdown ([how to measure](https://create.roblox.com/docs/performance-optimization/identify)).
- Test with `StreamingTargetRadius` at 64 once: some "part is missing" bugs only show then.

## Spread heavy work over frames
When one build takes longer than a frame, stop inside it:

```lua
local SHARE = 0.005 -- seconds of each frame for building
local began = os.clock()
local function rest()
	if os.clock() - began > SHARE then
		task.wait()
		began = os.clock()
	end
end
for i, triangle in triangles do
	add(triangle)
	if i % 48 == 0 then
		rest()
	end
end
```

- If several builders run at once, let them share **one** allowance per frame, or ten of them take ten shares.
- While a loading screen hides the picture, a larger share (25 ms) is fine.
- Stop the work when the player has left the area: check after each rest.
- Never calculate a large "warm-up" in one go at join. One of ours froze the picture for 0.8 s on a fast laptop (measured). Better: the server calculates it once and publishes the result.

## Weak devices and "simple graphics"
Give the player a switch. It should cut distances, counts, particles, shadows and animation rate, never anything needed to play.

Roblox chooses the graphics quality by itself and there is no documented way for a game to read the automatic level. A workaround we measured: on low levels no shadows are drawn, so a client can guess "weak device" when `Stats.SceneTriangleCount` is over 2,000 while `Stats.ShadowsDrawcallCount` is 0, several times in a row. This can change with any engine update, and it is wrong in a place without shadows. Treat it as a hint for the default, and let the switch decide.

## Shapes built at run time (EditableMesh)
- Turn on "Allow Mesh / Image APIs", or it fails in the published game ([docs](https://create.roblox.com/docs/reference/engine/classes/EditableMesh)).
- A client may only have a few editable meshes at once (about 8). Make them in turn through one queue, and destroy each when done. `CreateEditableMesh` returns `nil` when memory is full: have a stand-in.
- When the shape is finished, turn it into fixed content (`AssetService:CreateDataModelContentAsync`, or `CreateEditableMeshAsync` with `FixedSize`) to save memory.
- For parts nobody collides with, pass `CollisionFidelity = Box`. Building 45 meshes dropped from 2.4–4.0 s to 1.6–2.1 s (measured).
- Show a new shape once, soon after making it. We saw content that was made but not yet drawn never appear later, on a computer running Studio and a player side by side (measured; an engine quirk that may be gone).

## Letting go
- Hidden for a short time: `Parent = nil` and keep it.
- Gone for long, or many of them: `:Destroy()` and drop every reference. See [memory-and-leaks.md](memory-and-leaks.md).
