--!strict
-- example.client.luau: a small town of streets with round corners, crosswalks, lamps and cars that give way. A LocalScript in StarterPlayerScripts of the starter place;
-- `src` lies beside it under the name "Streets". The cars stop for you.
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local Net = require("./Streets/Net")
local Traffic = require("./Streets/Traffic")

local function part(size: Vector3, at: CFrame, colour: Color3): Part
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Parent = true, size, at, colour, workspace
	return p
end

local net = Net.new({ { { -60, 0 }, { 60, 0 }, { 60, 60 }, { -60, 60 }, { -60, 0 } }, { { 0, 0 }, { 0, 60 } }, { { -60, 30 }, { 60, 30 } } }, { wide = 10, round = 20 })
-- a ring of five streets instead: Net.new({ Net.ring(5, 80) }, { wide = 10, round = 30 })
local dark, white = Color3.fromRGB(80, 80, 90), Color3.fromRGB(240, 240, 240)
for i, s in net.segments do
	local a = net.nodes[s.a]
	local first, last = Net.length(net, i)
	local far = (first + last) / 2
	local middle = Vector3.new(a.x + s.ux * far, 0.05, a.z + s.uz * far)
	part(Vector3.new(net.wide, 0.1, last - first), CFrame.lookAlong(middle, Vector3.new(s.ux, 0, s.uz)), dark).Name = `Street{i}`
end
for i, n in net.nodes do
	local bend = Net.bend(net, i, 2)
	if bend then
		for k = 2, #bend do -- short pieces, a little longer than the step so that no wedge is open on the outside; every second one a hair higher
			local a, b = bend[k - 1], bend[k]
			local from, to = Vector3.new(a.x, 0.05 + k % 2 * 0.01, a.z), Vector3.new(b.x, 0.05 + k % 2 * 0.01, b.z)
			part(Vector3.new(net.wide, 0.1, (to - from).Magnitude * 1.5), CFrame.lookAt((from + to) / 2, to), dark).Name = `Bend{i}`
		end
	else
		part(Vector3.new(net.wide, 0.12, net.wide), CFrame.new(n.x, 0.06, n.z), dark) -- crossings; a hair above the streets
	end
end
for _, w in Net.walks(net) do
	for across = -3, 3, 2 do
		local at = Vector3.new(w.x - w.uz * across, 0.14, w.z + w.ux * across)
		part(Vector3.new(1, 0.02, 3), CFrame.lookAlong(at, Vector3.new(w.ux, 0, w.uz)), white)
	end
end
for _, l in Net.lamps(net, 24) do
	part(Vector3.new(0.4, 8, 0.4), CFrame.new(l.x, 4, l.z), dark)
	local lamp = part(Vector3.new(1, 0.6, 1.6), CFrame.lookAlong(Vector3.new(l.x + l.ux * 0.6, 8, l.z + l.uz * 0.6), Vector3.new(l.ux, 0, l.uz)), Color3.fromRGB(255, 220, 130))
	lamp.Material = Enum.Material.Neon
end

local traffic = Traffic.new(net, {
	cars = 8,
	blocked = function(x: number, z: number): boolean
		local character = Players.LocalPlayer.Character
		local at = character and character:GetPivot().Position
		return at ~= nil and (at.X - x) ^ 2 + (at.Z - z) ^ 2 < 16
	end,
})
local bodies: { BasePart } = {}
for i = 1, #traffic.cars do
	local body = part(Vector3.new(3, 2, 5), CFrame.identity, Color3.fromHSV(i / #traffic.cars, 0.7, 0.9))
	body.CanCollide = false
	bodies[i] = body
end
local places: { CFrame } = {}
RunService.RenderStepped:Connect(function(dt)
	Traffic.step(traffic, dt)
	for i, car in traffic.cars do
		local x, z, yaw = Traffic.at(traffic, car)
		places[i] = CFrame.new(x, 1.2, z) * CFrame.Angles(0, yaw, 0)
	end
	workspace:BulkMoveTo(bodies, places, Enum.BulkMoveMode.FireCFrameChanged)
end)
