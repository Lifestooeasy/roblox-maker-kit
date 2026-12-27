# Shots

A shot answers one question: what should the player look at now? Pick the size first, then decide if the camera needs to move at all.

## Shot sizes

| Shot | What fills the screen | Use it for |
|---|---|---|
| Wide | The whole place, people small | "Where am I?", the start of a scene |
| Full | One character, head to feet | Showing a new character, pet or outfit |
| Medium | Waist up | Talking, holding something |
| Close-up | The face or one object | A reaction, a prize |
| Insert | A detail | A key, a button, a crack in an egg |
| Over the shoulder | Past one person, at the other | Two characters talking |
| Reaction | Someone's face after something happened | Telling the player how to feel about it |

## Field of view (the "lens")

`Camera.FieldOfView` is the **vertical** angle in degrees, from 1 to 120. The default is 70 ([Camera reference](https://create.roblox.com/docs/reference/engine/classes/Camera)). The values below are starting points from practice, not rules.

| FieldOfView | Looks like | Good for |
|---|---|---|
| 80 to 90 | Stretched at the edges, fast | Speed, a boost |
| 70 | Normal Roblox play | Gameplay |
| 45 to 55 | Calm, a little flat | Wide cinematic shots |
| 25 to 35 | Flat, the background comes close | Faces, prizes, characters |

A smaller number zooms in. To keep the subject the same size, move the camera further back.

## Moves

| Move | What it says | Note |
|---|---|---|
| No move | "Watch this" | The safest choice. Good for jokes |
| Push in (slow) | "This matters" | Change distance by 5 to 15 percent |
| Pull out | "Look how big", or "the end" | Good last shot |
| Orbit | "Admire it" | A quarter turn is enough |
| Follow | "Come along" | Keep some room in front of the runner |
| Rise (crane) | "Here is the world" | Good first shot of a new area |
| Fast punch-in | "Boom" | Once per scene at most |

## Framing

- Put the eyes about a third from the top.
- Leave room in front of where someone looks or runs.
- Characters who talk stay on their own side: A on the left, B on the right, in every shot. If you jump the line between them, they seem to swap places.
- Between two cuts, change the angle by at least 30 degrees or clearly change the size. Two nearly equal views look like a glitch.
- Cut during a movement (a lid opening, a jump). The eye follows the movement and does not notice the cut.
- Keep the edges clear. Phones have buttons there.

## A camera path in Luau

Put this `ModuleScript` in `ReplicatedStorage`, call it `CameraPath`, and require it from a `LocalScript`. It glides through points, looks at one target, can be skipped, and gives the camera back.

```lua
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local CameraPath = {}

-- A smooth curve through the points (Catmull-Rom).
local function curve(points: { Vector3 }, alpha: number): Vector3
	local segments = #points - 1
	local scaled = math.clamp(alpha, 0, 1) * segments
	local i = math.min(math.floor(scaled), segments - 1) + 1
	local t = scaled - (i - 1)
	local p0 = points[math.max(i - 1, 1)]
	local p1, p2 = points[i], points[i + 1]
	local p3 = points[math.min(i + 2, #points)]
	return 0.5 * ((2 * p1) + (p2 - p0) * t
		+ (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
		+ (3 * p1 - p0 - 3 * p2 + p3) * t * t * t)
end

-- points: two or more positions. Returns a function that ends the shot at once.
function CameraPath.play(points: { Vector3 }, lookAt: Vector3, seconds: number, fov: number?): () -> ()
	assert(#points >= 2, "a path needs two points")
	local camera = workspace.CurrentCamera
	local oldType, oldFov = camera.CameraType, camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = fov or 50
	camera.Focus = CFrame.new(lookAt)

	local elapsed, done = 0, false
	local name = "CameraPath"

	local function stop()
		if done then
			return
		end
		done = true
		RunService:UnbindFromRenderStep(name)
		camera.CameraType = oldType
		camera.FieldOfView = oldFov
	end

	-- Players who asked for less motion see the last view, held still.
	local still = GuiService.ReducedMotionEnabled

	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		elapsed += dt
		local t = if still then 1 else math.min(elapsed / seconds, 1)
		local eased = t * t * (3 - 2 * t) -- slow start, slow end
		camera.CFrame = CFrame.lookAt(curve(points, eased), lookAt)
		if elapsed >= seconds then
			stop()
		end
	end)

	return stop
end

return CameraPath
```

```lua
-- LocalScript
local CameraPath = require(game:GetService("ReplicatedStorage"):WaitForChild("CameraPath"))
local stop = CameraPath.play(
	{ Vector3.new(0, 30, 60), Vector3.new(30, 18, 30), Vector3.new(20, 8, 0) },
	Vector3.new(0, 5, 0),
	4,
	45
)
-- Call stop() from your Skip button, and when the character respawns.
```

## Traps

- Forgetting to give the camera back. Test what happens if the player dies or leaves the area during a shot.
- With [instance streaming](https://create.roblox.com/docs/workspace/streaming), a far view can be empty. Call `Player:RequestStreamAroundAsync(position)` on the server before the shot.
- A scene the player cannot skip. The second time it is already too long.
- Moving the camera in every shot. Then no move means anything.
