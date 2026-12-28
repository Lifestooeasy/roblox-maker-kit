--!strict
-- example.client.luau: eight figures to pick up, carry and throw. A LocalScript in StarterPlayerScripts of the starter place; `src` lies in ReplicatedStorage
-- under the name "Grab", and example.server.luau runs beside it. With two players (Test tab) each sees what the other throws.
local ReplicatedStorage, RunService = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local folder = ReplicatedStorage:WaitForChild("Grab")
local Toss = require(folder:WaitForChild("Toss") :: ModuleScript) :: any
local Flail = require(folder:WaitForChild("Flail") :: ModuleScript) :: any
local Finger = require(folder:WaitForChild("Finger") :: ModuleScript) :: any
local Share = require(folder:WaitForChild("Share") :: ModuleScript) :: any
local held = ReplicatedStorage:WaitForChild("GrabHeld") :: UnreliableRemoteEvent
local thrown = ReplicatedStorage:WaitForChild("GrabThrown") :: RemoteEvent

local TALL = 4
type Figure = { id: number, model: Model, limbs: { { part: Part, joint: CFrame, side: number, leg: boolean } }, body: any, x: number, z: number, want: Vector3? }
local figures: { Figure } = {}

local function floor(x: number, z: number): (number, string)
	return 0, if math.abs(x) < 8 and math.abs(z + 20) < 8 then "pool" else "ground"
end

local function part(model: Model, size: Vector3, colour: Color3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.Size, p.Color, p.Parent = true, false, false, size, colour, model
	return p
end
for i = 1, 8 do
	local model = Instance.new("Model")
	model.Name, model.Parent = "Figure", workspace
	local shirt, skin = Color3.fromHSV(i / 8, 0.6, 0.9), Color3.fromRGB(240, 200, 160)
	-- joint: where a limb turns, seen from the ground between the feet; the limb hangs below it
	local limbs = {
		{ part = part(model, Vector3.new(1.6, 1.6, 0.9), shirt), joint = CFrame.new(0, 3, 0), side = 0, leg = false },
		{ part = part(model, Vector3.new(1.1, 1.1, 1.1), skin), joint = CFrame.new(0, 4.5, 0), side = 0, leg = false },
		{ part = part(model, Vector3.new(0.5, 1.5, 0.5), skin), joint = CFrame.new(-1.1, 2.9, 0), side = -1, leg = false },
		{ part = part(model, Vector3.new(0.5, 1.5, 0.5), skin), joint = CFrame.new(1.1, 2.9, 0), side = 1, leg = false },
		{ part = part(model, Vector3.new(0.6, 1.5, 0.6), shirt), joint = CFrame.new(-0.45, 1.5, 0), side = -1, leg = true },
		{ part = part(model, Vector3.new(0.6, 1.5, 0.6), shirt), joint = CFrame.new(0.45, 1.5, 0), side = 1, leg = true },
	}
	figures[i] = { id = i, model = model, limbs = limbs, body = nil, x = i * 5 - 22, z = 0 }
end

local function draw(f: Figure, now: number)
	local root = if f.body then Flail.body(f.body, now) else CFrame.new(f.x, 0, f.z)
	local arm, leg = Flail.limbs(if f.body then f.body.phase else "", now)
	for _, limb in f.limbs do
		local turn = if limb.side == 0 then CFrame.identity elseif limb.leg then CFrame.Angles(limb.side * leg, 0, 0) else CFrame.Angles(0, 0, limb.side * arm)
		limb.part.CFrame = root * limb.joint * turn * CFrame.new(0, if limb.side == 0 then 0 else -limb.part.Size.Y / 2, 0)
	end
end

local send = Share.sender(function(message)
	if message[2] == "held" then
		held:FireServer(message)
	else
		thrown:FireServer(message)
	end
end)

Finger.new({
	pick = function(ray: Ray)
		local best, least = nil, 3 -- studs beside the middle of a figure that still count: generous, fingers are wide
		for _, f in figures do
			local middle = if f.body then Vector3.new(f.body.x, f.body.y + 2, f.body.z) else Vector3.new(f.x, 2, f.z)
			local d, way = middle - ray.Origin, ray.Direction.Unit
			local beside = (d - way * d:Dot(way)).Magnitude
			if beside < least then
				best, least = f, beside
			end
		end
		return best
	end,
	lift = function(f: Figure)
		f.want = nil
		local x, z = if f.body then f.body.x else f.x, if f.body then f.body.z else f.z
		f.body = Toss.take(x, 0, z, TALL)
	end,
	drag = function(f: Figure, ray: Ray, dt: number)
		-- carried on a level over the ground: the finger's ray meets it somewhere
		local k = (7 - ray.Origin.Y) / math.min(ray.Direction.Y, -0.05)
		local at = ray.Origin + ray.Direction * math.clamp(k, 0, 300)
		Toss.pull(f.body, at.X, at.Y, at.Z, dt)
		send.held(os.clock(), f.id, f.body)
	end,
	drop = function(f: Figure)
		Toss.let(f.body)
		send.thrown(f.id, f.body)
	end,
})

local function heard(_player: number, m: { any })
	local f = figures[m[1]]
	if not f then
		return
	end
	if m[2] == "fly" then
		f.body, f.want = Toss.fly(m[3], m[4], m[5], m[6], m[7], m[8], TALL), nil
	else
		if not f.body or f.body.phase ~= "held" then
			f.body = Toss.take(f.x, 0, f.z, TALL)
		end
		f.want = Vector3.new(m[3], m[4], m[5])
	end
end
held.OnClientEvent:Connect(heard)
thrown.OnClientEvent:Connect(heard)

RunService.RenderStepped:Connect(function(dt)
	for _, f in figures do
		if f.body then
			if f.want then -- somebody else's hand: glide after it
				Toss.pull(f.body, f.want.X, f.want.Y, f.want.Z, dt)
			end
			local what, kind = Toss.step(f.body, dt, floor)
			if what == "landed" and kind == "pool" then
				print("Splash!")
			elseif what == "up" then
				f.x, f.z, f.body = f.body.x, f.body.z, nil
			end
		end
		draw(f, os.clock())
	end
end)
