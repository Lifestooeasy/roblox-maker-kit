--!strict
-- example.client.luau: a little bus that drives round a square with two stops. A LocalScript in StarterPlayerScripts of the starter place; `src` lies beside it
-- under the name "Rides". Hop on at a stop and stand on it. Two residents ride along; every player sees the bus in the same place, and nothing is sent.
local Players, RunService = game:GetService("Players"), game:GetService("RunService")
local Route = require("./Rides/Route")
local Carry = require("./Rides/Carry")

local function part(name: string, size: Vector3, colour: Color3, collide: boolean): Part
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.Size, p.Color, p.Parent = name, true, collide, size, colour, workspace
	return p
end

local route = Route.new({ { -40, -40 }, { 40, -40 }, { 40, 40 }, { -40, 40 } }, { speed = 14, wait = 5, stops = { 1, 3 }, round = 8 })
local deck = part("Deck", Vector3.new(7, 0.6, 12), Color3.fromRGB(240, 190, 60), true)
-- what rides on the deck: a part and where it sits, seen from the middle of the deck
local aboard = {
	{ part = part("Cab", Vector3.new(7, 3, 2), Color3.fromRGB(200, 90, 60), true), at = CFrame.new(0, 1.8, -5) },
	{ part = part("Guest", Vector3.new(1.4, 2.2, 1), Color3.fromRGB(80, 160, 230), false), at = CFrame.new(-2, 1.4, 1) },
	{ part = part("Guest", Vector3.new(1.4, 2.2, 1), Color3.fromRGB(230, 100, 160), false), at = CFrame.new(2, 1.4, 3) },
}

local function place()
	local x, z, yaw, stop = Route.at(route, workspace:GetServerTimeNow())
	deck.CFrame = CFrame.new(x, 1.2, z) * CFrame.Angles(0, yaw, 0)
	for i, rider in aboard do
		local bob = if i > 1 and not stop then math.abs(math.sin(os.clock() * 7 + i)) * 0.15 else 0
		rider.part.CFrame = deck.CFrame * rider.at * CFrame.new(0, bob, 0)
	end
end
place()
local carry = Carry.new(deck)
RunService.PreSimulation:Connect(function()
	place()
	carry(Players.LocalPlayer.Character)
end)
