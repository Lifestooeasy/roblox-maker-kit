--!strict
-- example.client.luau: the twelve in a row. A LocalScript in StarterPlayerScripts of the starter place; in ReplicatedStorage a Folder "Buildings" with the files of
-- `src` and, beside them, Poly.luau from ../shapes/src. Walk away and they get simpler. Press G: they grow again, with a small show.
local ReplicatedStorage, RunService, UserInputService = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("UserInputService")
local folder = ReplicatedStorage:WaitForChild("Buildings")
local Poly = require(folder:WaitForChild("Poly") :: ModuleScript) :: any
local Catalogue = require(folder:WaitForChild("Catalogue") :: ModuleScript) :: any
local Sizes = require(folder:WaitForChild("Sizes") :: ModuleScript) :: any
local Grow = require(folder:WaitForChild("Grow") :: ModuleScript) :: any

type Lot = { name: string, at: Vector3, parts: { BasePart }, level: number, born: number }
local lots: { Lot } = {}

-- Each size is baked once and then only moved in and out of sight.
for i, name in Catalogue.NAMES do
	local at = Vector3.new((i - 1) * 18 - 99, 0, -40)
	local parts = {}
	for level = 1, 3 do
		local pen = Poly.new(i)
		Catalogue.draw(pen, name, level)
		parts[level] = pen:build(name)
	end
	lots[i] = { name = name, at = at, parts = parts, level = 0, born = os.clock() + i * 0.15 }
end

local home: { [BasePart]: { size: Vector3, middle: Vector3 } } = {}
for _, lot in lots do
	for _, part in lot.parts do
		home[part] = { size = part.Size, middle = part.Position }
	end
end

RunService.RenderStepped:Connect(function()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, lot in lots do
		local t = os.clock() - lot.born
		local tall, wide, there = Grow.pose(t)
		local level = Sizes.level((eye - lot.at).Magnitude, home[lot.parts[3]].size.Y, if lot.level > 0 then lot.level else nil)
		lot.level = level
		for i, part in lot.parts do
			local shown = i == level and (there or t > 0)
			part.Parent = if shown then workspace else nil
			if shown then
				local own = home[part]
				part.Size = own.size * Vector3.new(wide, tall, wide)
				-- the foot stays on the ground
				part.Position = lot.at + Vector3.new(own.middle.X * wide, own.middle.Y * tall, own.middle.Z * wide)
			end
		end
	end
end)

UserInputService.InputBegan:Connect(function(input, used)
	if not used and input.KeyCode == Enum.KeyCode.G then
		for i, lot in lots do
			lot.born = os.clock() + i * 0.15
		end
	end
end)
