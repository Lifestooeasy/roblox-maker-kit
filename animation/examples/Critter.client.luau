--!strict
-- A little animal made of parts that walks in a circle, hops, breathes, flops its ears and looks at you.
-- No uploads. Put into StarterPlayer > StarterPlayerScripts as a LocalScript. License: MIT.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CENTRE = Vector3.new(0, 0, -20) -- y is the ground height: move this onto your floor
local RADIUS, SPEED = 8, 5 -- studs, studs a second
local LEG, SWING = 1.4, 0.55 -- leg length in studs, swing in radians
local CYCLE = 4 * LEG * math.sin(SWING) -- studs walked in one step cycle, so the feet do not skate
local HOP_HEIGHT, HOP_EVERY = 2.5, 4

local folder = Instance.new("Folder")
folder.Name = "Critter"
folder.Parent = workspace

local function make(size: Vector3, colour: Color3): (Part, Vector3)
	local part = Instance.new("Part")
	part.Size, part.Color, part.Material = size, colour, Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.Parent = folder
	return part, size
end

local FUR, DARK = Color3.fromRGB(235, 150, 60), Color3.fromRGB(80, 45, 30)
local body, bodySize = make(Vector3.new(2, 1.6, 2.8), FUR)
local head, headSize = make(Vector3.new(1.6, 1.4, 1.4), FUR)
local tail, tailSize = make(Vector3.new(0.4, 0.4, 1.6), DARK)
local ears = {
	{ part = make(Vector3.new(0.4, 1, 0.2), DARK), side = -1 },
	{ part = make(Vector3.new(0.4, 1, 0.2), DARK), side = 1 },
}
local eyes = {
	{ part = make(Vector3.new(0.25, 0.3, 0.1), DARK), side = -1 },
	{ part = make(Vector3.new(0.25, 0.3, 0.1), DARK), side = 1 },
}
-- offset: where in the step cycle each leg is (these four make a trot). The front of the animal is -Z.
local legs = {
	{ part = make(Vector3.new(0.5, LEG, 0.5), DARK), x = -0.7, z = -1, offset = 0 },
	{ part = make(Vector3.new(0.5, LEG, 0.5), DARK), x = 0.7, z = -1, offset = 0.5 },
	{ part = make(Vector3.new(0.5, LEG, 0.5), DARK), x = -0.7, z = 1, offset = 0.5 },
	{ part = make(Vector3.new(0.5, LEG, 0.5), DARK), x = 0.7, z = 1, offset = 0 },
}

local time_, walked, phase = 0, 0, 0
local headYaw, headPitch = 0, 0
local earAngle, earSpeed, lastHeight = 0, 0, 0

-- how tall the body is for its normal height (1), during and around a hop that began at t = 0
local function hop(t: number, air: number): (number, number)
	if t < 0.12 then
		return 0, 1 - 0.3 * math.sin(t / 0.12 * math.pi / 2) -- crouch
	end
	local u = (t - 0.12) / air
	if u < 1 then
		return 4 * HOP_HEIGHT * u * (1 - u), 1 + 0.3 * math.abs(1 - 2 * u) -- stretched when fast
	end
	local after = t - 0.12 - air
	if after < 0.3 then
		return 0, 1 - 0.3 * math.exp(-10 * after) * math.cos(20 * after) -- land and wobble
	end
	return 0, 1
end

local function step(dt: number)
	dt = math.min(dt, 0.1)
	time_ += dt
	walked += SPEED * dt
	phase = (phase + SPEED * dt / CYCLE) % 1

	local angle = walked / RADIUS
	local at = CENTRE + Vector3.new(math.cos(angle) * RADIUS, 0, math.sin(angle) * RADIUS)
	local ahead = Vector3.new(-math.sin(angle), 0, math.cos(angle))
	local root = CFrame.lookAt(at, at + ahead) -- on the ground, facing where it goes

	local air = math.sqrt(8 * HOP_HEIGHT / workspace.Gravity)
	local height, tall = hop(time_ % HOP_EVERY, air)
	tall *= 1 + 0.03 * math.sin(time_ * 2) -- breathing
	local wide = 1 / math.sqrt(tall) -- same volume
	local walking = if height > 0 then 0.2 else 1
	local bounce = 0.15 * math.abs(math.sin(2 * math.pi * phase)) * walking
	local base = root * CFrame.new(0, height, 0)

	-- a point of the animal, measured from the ground under it, squashed with it
	local function point(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x * wide, y * tall, z * wide)
	end
	local function squashed(part: Part, size: Vector3, cf: CFrame)
		part.Size = Vector3.new(size.X * wide, size.Y * tall, size.Z * wide)
		part.CFrame = cf
	end

	local bodyAt = point(0, LEG + bodySize.Y / 2 + bounce - 0.1, 0)
	squashed(body, bodySize, bodyAt)

	for _, leg in legs do
		local turn = 2 * math.pi * (phase + leg.offset)
		local swing = SWING * math.sin(turn) * walking
		local lift = 0.3 * math.max(0, math.cos(turn)) * walking
		local hip = point(leg.x, LEG + lift, leg.z)
		leg.part.Size = Vector3.new(0.5 * wide, LEG * tall, 0.5 * wide)
		leg.part.CFrame = hip * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -LEG * tall / 2, 0)
	end

	-- head: look at the player if they are in front, else straight ahead
	local neck = point(0, LEG + bodySize.Y + bounce, -1.4)
	local yaw, pitch = 0, 0
	local character = Players.LocalPlayer.Character
	local theirs = character and character:FindFirstChild("Head") :: BasePart?
	if theirs then
		local to = neck:PointToObjectSpace(theirs.Position)
		local y = math.atan2(-to.X, -to.Z)
		if math.abs(y) < 2 and to.Magnitude < 40 then
			yaw = math.clamp(y, -1.2, 1.2)
			pitch = math.clamp(math.atan2(to.Y, math.sqrt(to.X ^ 2 + to.Z ^ 2)), -0.6, 0.6)
		end
	end
	local k = 1 - math.exp(-8 * dt)
	headYaw += (yaw - headYaw) * k
	headPitch += (pitch - headPitch) * k
	local look = neck * CFrame.fromOrientation(headPitch, headYaw, 0)
	squashed(head, headSize, look)

	local blink = if time_ % 3.3 < 0.1 then 0.2 else 1
	for _, eye in eyes do
		eye.part.Size = Vector3.new(0.25, 0.3 * blink, 0.1)
		eye.part.CFrame = look * CFrame.new(eye.side * 0.35 * wide, 0.15 * tall, -headSize.Z * wide / 2)
	end

	-- ears: a spring, pushed by the up and down movement of the animal
	local rise = (height + bounce - lastHeight) / math.max(dt, 1e-3)
	lastHeight = height + bounce
	local want = math.clamp(rise * 0.04, -0.9, 0.9)
	local steps = math.max(1, math.ceil(dt * 100))
	local h = dt / steps
	for _ = 1, steps do
		earSpeed += ((want - earAngle) * 14 ^ 2 - earSpeed * 2 * 0.35 * 14) * h
		earAngle += earSpeed * h
	end
	for _, ear in ears do
		local foot = look * CFrame.new(ear.side * 0.5 * wide, headSize.Y * tall / 2, 0)
		ear.part.CFrame = foot * CFrame.Angles(earAngle, 0, -ear.side * 0.2) * CFrame.new(0, 0.5, 0)
	end

	local root_ = point(0, LEG + bodySize.Y * 0.8 + bounce, bodySize.Z / 2)
	local wag = 0.5 * math.sin(time_ * 7)
	tail.CFrame = root_ * CFrame.Angles(0.5, wag, 0) * CFrame.new(0, 0, tailSize.Z / 2)
end

RunService.PreRender:Connect(step)
