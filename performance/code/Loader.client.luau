--!strict
-- MIT licence. A LocalScript: draws a field of demo trees at two levels of detail. Needs LoaderPlan in ReplicatedStorage.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Plan = require(ReplicatedStorage:WaitForChild("LoaderPlan") :: any) :: any

local SETTINGS = {
	normal = { full = 90, far = 320, gap = 12, budget = 1500 },
	simple = { full = 45, far = 180, gap = 12, budget = 500 },
}
local LOOK = 0.25 -- seconds between two plans

-- THE FACTS. In a real game they come from the server; here: a grid of trees
local things = {}
for i = -12, 12 do
	for j = -12, 12 do
		table.insert(things, { id = #things + 1, x = i * 28 + 9, z = j * 28 + 9, cost = { full = 6, far = 2 } })
	end
end

-- THE LOOKS. Each level is built once, then cloned
local function part(model: Model, size: Vector3, at: Vector3, color: Color3, ball: boolean?)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = if ball then Enum.PartType.Ball else Enum.PartType.Block
	p.Size, p.Position, p.Color, p.Parent = size, at, color, model
end
local WOOD, LEAF = Color3.fromRGB(138, 90, 72), Color3.fromRGB(95, 168, 120)
local MAKE = {
	full = function(): Model -- 6 parts
		local m = Instance.new("Model")
		part(m, Vector3.new(1.4, 6, 1.4), Vector3.new(0, 3, 0), WOOD)
		for _, at in { Vector3.new(0, 9, 0), Vector3.new(2, 7.5, 0), Vector3.new(-2, 7.5, 1), Vector3.new(0, 7.5, -2), Vector3.new(0, 11, 0) } do
			part(m, Vector3.one * 4.5, at, LEAF, true)
		end
		return m
	end,
	far = function(): Model -- 2 parts, same outline and colour
		local m = Instance.new("Model")
		part(m, Vector3.new(1.4, 6, 1.4), Vector3.new(0, 3, 0), WOOD)
		part(m, Vector3.one * 8, Vector3.new(0, 9, 0), LEAF, true)
		return m
	end,
}
local templates: { [string]: Model } = {}
local function copy(level: string): Model
	local made = templates[level]
	if not made then
		made = (MAKE :: any)[level]() :: Model
		made.WorldPivot = CFrame.new()
		templates[level] = made
	end
	return made:Clone()
end

-- THE SETTING "Simple graphics": the button flips it; your own settings screen can do the same
local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Loaded", workspace

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "LoaderDemo", false
local button = Instance.new("TextButton")
button.AnchorPoint, button.Position, button.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8), UDim2.fromOffset(360, 36)
button.Parent, gui.Parent = gui, player:WaitForChild("PlayerGui")

local have: { [number]: string } = {}
local models: { [number]: Model } = {}
local want: { [number]: string }, used = {}, 0
local due = 0.0

local function label()
	local simple = player:GetAttribute("SimpleGraphics") == true
	button.Text = `Simple graphics: {if simple then "on" else "off"}  ({used} parts wanted)`
end
button.Activated:Connect(function()
	player:SetAttribute("SimpleGraphics", not player:GetAttribute("SimpleGraphics"))
	due = 0
end)

local function change(id: number)
	local level, old = want[id], models[id]
	if level then
		local model = copy(level)
		model:PivotTo(CFrame.new(things[id].x, 0, things[id].z))
		model.Parent = folder -- the new one first, then the old one goes: no gap
		models[id] = model
	else
		models[id] = nil
	end
	have[id] = level
	if old then
		old:Destroy()
	end
end

RunService.Heartbeat:Connect(function(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	due -= dt
	if due <= 0 then
		due = LOOK
		local s = if player:GetAttribute("SimpleGraphics") then SETTINGS.simple else SETTINGS.normal
		want, used = Plan.plan(things, eye.X, eye.Z, have, s)
		label()
	end
	local id = Plan.nextJob(things, eye.X, eye.Z, have, want) -- one change a frame
	if id then
		change(id)
	end
end)
