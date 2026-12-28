--!strict
-- Orbit.luau: a camera that looks at a point on the ground from all round, for building. Sums only (CFrame), no input.
--   local orbit = Orbit.new()      Orbit.drag(orbit, px, py, pixelsHigh)     Orbit.turn(orbit, dyaw, dpitch)     Orbit.zoom(orbit, times)
--   camera.CameraType = Enum.CameraType.Scriptable          camera.CFrame = Orbit.cframe(orbit, dt)
local Orbit = {}

export type Orbit = { x: number, z: number, yaw: number, pitch: number, far: number, shown: CFrame? }
Orbit.LOW, Orbit.HIGH = math.rad(20), math.rad(85) -- never under the ground, never straight down
Orbit.NEAR, Orbit.FAR = 20, 220

function Orbit.new(x: number?, z: number?): Orbit
	return { x = x or 0, z = z or 0, yaw = 0, pitch = math.rad(50), far = 80, shown = nil }
end

-- Pull the land along with the finger: a whole screen of pixels is about 1.4 times the distance.
function Orbit.drag(o: Orbit, px: number, py: number, pixelsHigh: number)
	local per = o.far * 1.4 / math.max(1, pixelsHigh)
	local cos, sin = math.cos(o.yaw), math.sin(o.yaw)
	local side, ahead = -px * per, -py * per / math.sin(o.pitch)
	o.x += side * cos + ahead * sin
	o.z += -side * sin + ahead * cos
end

function Orbit.turn(o: Orbit, yaw: number, pitch: number)
	o.yaw = (o.yaw + yaw) % (2 * math.pi)
	o.pitch = math.clamp(o.pitch + pitch, Orbit.LOW, Orbit.HIGH)
end

function Orbit.zoom(o: Orbit, times: number)
	o.far = math.clamp(o.far * times, Orbit.NEAR, Orbit.FAR)
end

function Orbit.cframe(o: Orbit, dt: number?): CFrame
	local goal = CFrame.new(o.x, 0, o.z) * CFrame.Angles(0, o.yaw, 0) * CFrame.Angles(-o.pitch, 0, 0) * CFrame.new(0, 0, o.far)
	local shown = o.shown
	o.shown = if shown and dt then shown:Lerp(goal, 1 - math.exp(-14 * dt)) else goal
	return o.shown :: CFrame
end

return Orbit
