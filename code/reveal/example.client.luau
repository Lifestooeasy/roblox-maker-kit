--!strict
-- example.client.luau: press R: a cube hops, cracks, falls open and shows a ball in a beam. Tap or click to skip. A LocalScript in StarterPlayerScripts of the
-- starter place; `src` lies beside it under the name "Reveal". The odds stand above it all the time.
local Players, RunService, UserInputService = game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService")
local Reveal = require("./Reveal/Reveal")

local function part(size: Vector3, colour: Color3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.Size, p.Color, p.Parent = true, false, size, colour, workspace
	return p
end

local AT, SIDE = CFrame.new(0, 0, -20), 4
local WOOD = Color3.fromRGB(230, 180, 90)
local walls = {}
for i = 1, 4 do
	walls[i] = part(Vector3.new(SIDE, SIDE, 0.3), WOOD)
end
local lid = part(Vector3.new(SIDE, 0.3, SIDE), WOOD)
local cracks = {}
for i = 1, 6 do
	cracks[i] = part(Vector3.new(0.15, 1.6, 0.05), Color3.new(1, 1, 0.8))
	cracks[i].Material = Enum.Material.Neon
end
local beam = part(Vector3.new(1, 1, 1), Color3.fromRGB(255, 245, 200))
beam.Material, beam.Shape = Enum.Material.Neon, Enum.PartType.Cylinder
local thing = part(Vector3.new(2, 2, 2), Color3.fromRGB(90, 170, 230))
thing.Shape = Enum.PartType.Ball

local function show(t: number)
	local pose = Reveal.pose(t)
	local base = AT * CFrame.new(0, pose.high, 0)
	local tall = SIDE * pose.squash
	for i, wall in walls do
		wall.Size = Vector3.new(SIDE, tall, 0.3)
		-- each wall turns about its lower edge, outwards
		wall.CFrame = base * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -SIDE / 2) * CFrame.Angles(-pose.fall * math.pi / 2, 0, 0) * CFrame.new(0, tall / 2, 0)
	end
	lid.CFrame = base * CFrame.new(0, tall + pose.fall * 6, pose.fall * 5) * CFrame.Angles(pose.fall * 2, 0, 0)
	lid.Transparency = pose.fall
	for i, crack in cracks do
		local there = pose.cracks * #cracks >= i and pose.fall == 0
		crack.Transparency = if there then 0 else 1
		crack.CFrame = base * CFrame.new(-1.6 + (i - 1) * 0.64, tall * (0.3 + 0.4 * (i % 2)), SIDE / 2 + 0.18) * CFrame.Angles(0, 0, if i % 2 == 0 then 0.6 else -0.5)
	end
	beam.Size = Vector3.new(math.max(0.05, pose.beam * 24), 2.6, 2.6)
	beam.CFrame = AT * CFrame.new(0, beam.Size.X / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	beam.Transparency = 1 - pose.beam * 0.55
	thing.Transparency = if pose.fall > 0 then 0 else 1
	thing.CFrame = AT * CFrame.new(0, 1 + pose.rise * 3.5, 0)
end

local began: number? = nil
show(0)
RunService.RenderStepped:Connect(function()
	if began then
		show(os.clock() - began)
	end
end)
UserInputService.InputBegan:Connect(function(input, used)
	if used then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		began = os.clock()
	elseif began and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		began = os.clock() - Reveal.LONG
	end
end)

local screen = Instance.new("ScreenGui")
screen.ResetOnSpawn, screen.Parent = false, Players.LocalPlayer:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.Size, label.Position, label.TextSize = UDim2.fromOffset(360, 32), UDim2.new(0.5, -180, 0, 60), 18
label.Text, label.Parent = table.concat(Reveal.odds({ { "Blue ball", 70 } :: { any }, { "Red ball", 25 }, { "Gold ball", 5 } }), "   "), screen
