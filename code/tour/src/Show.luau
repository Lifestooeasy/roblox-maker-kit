--!strict
-- Show.luau: "Show me": the camera flies there, stays a moment and comes back. It never moves the one who plays, and any step they take ends it.
--   local show = Show.new({ root = () -> BasePart?, calm = () -> boolean })
--     show:go(point, after?) -> boolean     false: it is on already, the camera is the game's own just now, or `calm` (then light the way instead)     show:step(dt)     show:stop()     show.on
local THERE, STAY, BACK = 0.75, 1.2, 0.6 -- seconds
local FAR, HIGH = 24, 13 -- studs before and over the thing
local Show = {}
Show.__index = Show

function Show.new(o: any): any
	return setmetatable({ o = o, on = false, t = 0 }, Show)
end
local function soft(u: number): number
	return u * u * u * (u * (6 * u - 15) + 10)
end
function Show.go(self: any, point: Vector3, after: (() -> ())?): boolean
	local camera, root = workspace.CurrentCamera, self.o.root()
	if self.on or self.o.calm() or not root or camera.CameraType ~= Enum.CameraType.Custom then
		return false
	end
	local flat = Vector3.new(point.X - root.Position.X, 0, point.Z - root.Position.Z) -- seen from the side one stands on
	local ahead = if flat.Magnitude > 1 then flat.Unit else Vector3.zAxis
	self.from, self.to = camera.CFrame, CFrame.lookAt(point - ahead * FAR + Vector3.new(0, HIGH, 0), point + Vector3.new(0, 2, 0))
	self.on, self.t, self.after, self.stood, self.was = true, 0, after, root.Position, camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable
	return true
end
function Show.step(self: any, dt: number)
	if not self.on then
		return
	end
	self.t += dt
	local root, t = self.o.root(), self.t
	if not root or t < THERE + STAY and (root.Position - self.stood).Magnitude > 3 then -- they walk: back at once
		self:stop()
		return
	end
	local u = if t < THERE then soft(t / THERE) elseif t < THERE + STAY then 1 else 1 - soft(math.min(1, (t - THERE - STAY) / BACK))
	workspace.CurrentCamera.CFrame = self.from:Lerp(self.to, u)
	if t >= THERE + STAY + BACK then
		self:stop()
	end
end
function Show.stop(self: any)
	if self.on then
		self.on = false
		workspace.CurrentCamera.CameraType = self.was
		if self.after then
			self.after()
		end
	end
end
return Show
