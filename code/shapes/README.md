# shapes: trees and houses from a few lines

For low-poly things without a modelling program and without an upload. You draw boxes, balls, roofs and turned shapes; the script turns them into **one** MeshPart with a colour for each facet.

See it: `rojo build shapes/demo.project.json -o build/shapes.rbxl`, open the file in Studio, press Play and look ahead: a house and three trees.

## Use it
In a **LocalScript**. Put `src` into ReplicatedStorage as a folder `shapes`.

```lua
local Poly = require(game:GetService("ReplicatedStorage"):WaitForChild("shapes"):WaitForChild("Poly"))

local p = Poly.new(3) -- another number, another crumple
p:turned(CFrame.new(), { { 0, 0 }, { 0.8, 0 }, { 0.4, 4 } }, 6, Color3.fromHex("8A5A36"), 0.1) -- { radius, height }
p:ball(CFrame.new(0, 5, 0), Vector3.new(2.5, 2, 2.5), function(_middle, normal)
	return Color3.fromHex(if normal.Y > 0.3 then "9BDB5A" else "4FA345") -- lighter on top
end)
local tree = p:build("Tree", true) -- one mesh; waits a moment
tree.CFrame = CFrame.new(10, 0, -20) * tree.CFrame
tree.Parent = workspace
```

## Files

| File | What it is |
|---|---|
| `src/Poly.luau` | everything; its first lines list all shapes |
| `src/Thin.luau` | the same drawing with fewer triangles, for far away: `p.triangles = Thin(p.triangles, 60)` before `build` |
| `example.client.luau` | a tree and a house |
| `demo.project.json` | a place that shows the example |
| `shapes.spec.luau` | the tests: closed, facets outwards, count of triangles |

## What it costs

| Shape | Triangles |
|---|---|
| box, roof | 12, 8 |
| ball with detail 0, 1, 2 | 20, 80, 320 |
| the tree of the example | 210 |
| the house of the example | 184 |
| the most in one mesh | [20,000](https://create.roblox.com/docs/reference/engine/classes/EditableMesh) |

(Counted by the tests.) Each finished shape is one part. Making them costs time on the player's device, each time they join. We have not measured this version; for a similar one see [smart loading](../../performance/smart-loading.md). Make one tree and `:Clone()` it, instead of building fifty.

## When not to use it
- **Players stand on it or bump into it.** It is made on each device; the server does not know it. Let the server place a simple invisible part of the same size.
- **Faces, animals, anything with soft curves.** Use a modelling program or a generator: [ways to get models](../../modeling/ways-to-get-models.md).
- **A few boxes.** Plain parts are simpler, and you see them while you build.
- **A whole world.** Uploaded meshes can get far versions from Roblox and load while you walk; these do not, as far as we know.

## Traps
- In a published game you get only stand-ins (plain boxes and balls) until you switch on **Allow Mesh / Image APIs** (Studio: Experience Settings, Security).
- The same stand-in comes where a device has no memory left. Its attribute `StandIn` says why. To see how that looks, put `error("test")` into the first line of `bake`.
- `build` waits. Call it inside `task.spawn` when something else must go on.
- Draw around 0, 0, 0 with the foot at height 0. Then `CFrame.new(place) * part.CFrame` puts it onto the ground.
- The part keeps its colours only while `part.Color` is white: Roblox multiplies the two.
