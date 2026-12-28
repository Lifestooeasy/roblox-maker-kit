--!strict
-- Finger.luau: one finger or the mouse on somebody (a LocalScript). It tells tap, lift, drag and let go apart, and keeps the camera still while somebody hangs.
--   * Somebody is lifted as soon as the finger pulls, or after it has rested on them for a moment. A short press without moving is a tap.
--   * A press on nothing is left alone: the camera and your other controls get it.
--
--   Finger.new({ pick = function(ray) -> thing?, tap = function(thing), lift = function(thing), drag = function(thing, ray, dt), drop = function(thing) })
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Finger = {}
Finger.PULL = 8 -- pixels of movement that lift
Finger.REST = 0.3 -- seconds of resting that lift

export type Hooks = {
	pick: (ray: Ray) -> any,
	tap: ((thing: any) -> ())?,
	lift: (thing: any) -> (),
	drag: (thing: any, ray: Ray, dt: number) -> (),
	drop: (thing: any) -> (),
}

function Finger.new(hooks: Hooks): () -> ()
	local input: InputObject? = nil
	local thing: any, lifted, since, start = nil, false, 0, Vector2.zero
	local at = Vector2.zero
	local before: Enum.CameraType? = nil

	local function ray(): Ray
		return workspace.CurrentCamera:ScreenPointToRay(at.X, at.Y)
	end
	local function raise()
		lifted = true
		hooks.lift(thing)
	end
	local function finish(cancelled: boolean)
		if not input then
			return
		end
		local who, was = thing, lifted
		input, thing, lifted = nil, nil, false
		if before then
			workspace.CurrentCamera.CameraType, before = before, nil
		end
		if was then
			hooks.drop(who)
		elseif not cancelled and hooks.tap then
			hooks.tap(who)
		end
	end

	local connections = {
		UserInputService.InputBegan:Connect(function(new, used)
			local press = new.UserInputType == Enum.UserInputType.MouseButton1 or new.UserInputType == Enum.UserInputType.Touch
			if used or input or not press then
				return
			end
			at = Vector2.new(new.Position.X, new.Position.Y)
			local found = hooks.pick(ray())
			if found then
				input, thing, lifted, since, start = new, found, false, os.clock(), at
				-- the camera holds still, or the same finger would turn it
				before = workspace.CurrentCamera.CameraType
				workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
			end
		end),
		UserInputService.InputChanged:Connect(function(new)
			-- a finger keeps its own InputObject; the mouse moves as another one
			if input and (new == input or (new.UserInputType == Enum.UserInputType.MouseMovement and input.UserInputType == Enum.UserInputType.MouseButton1)) then
				at = Vector2.new(new.Position.X, new.Position.Y)
			end
		end),
		UserInputService.InputEnded:Connect(function(new)
			if input and new.UserInputType == input.UserInputType and (new == input or new.UserInputType == Enum.UserInputType.MouseButton1) then
				finish(false)
			end
		end),
		UserInputService.WindowFocusReleased:Connect(function()
			finish(true)
		end),
		RunService.RenderStepped:Connect(function(dt)
			if not input then
				return
			end
			if not lifted and ((at - start).Magnitude >= Finger.PULL or os.clock() - since >= Finger.REST) then
				raise()
			end
			if lifted then
				hooks.drag(thing, ray(), dt)
			end
		end),
	}
	return function()
		finish(true)
		for _, connection in connections do
			connection:Disconnect()
		end
	end
end

return Finger
