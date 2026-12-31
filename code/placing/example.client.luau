--!strict
-- example.client.luau: build on a small plot with a street. A LocalScript in StarterPlayerScripts of the starter place; `src` lies beside it under the name "Placing".
-- Pull a house from where it stands: the cells under it are green, red or pale. Near another house it clicks wall to wall, and the shared wall lights up. Let go on green. T (or the button) turns, again stops. Z takes back.
-- Pull the ground: the camera moves. Right mouse: round and up. Wheel: nearer. Q and E: round.
local RunService, UserInputService = game:GetService("RunService"), game:GetService("UserInputService")
local Grid = require("./Placing/Grid")
local Hold = require("./Placing/Hold")
local Undo = require("./Placing/Undo")
local Orbit = require("./Placing/Orbit")
local Walls = require("./Placing/Walls")

local CELL = 2
local grid, undo, orbit = Grid.new(CELL, 30, 30), Undo.new(), Orbit.new()
local streets = { { -30, 0, 30, 0, 4 } } -- ax, az, bx, bz, half its width

local function part(size: Vector3, at: CFrame, colour: Color3): Part
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color, p.Parent = true, size, at, colour, workspace
	return p
end
part(Vector3.new(60, 1, 60), CFrame.new(0, -0.5, 0), Color3.fromRGB(110, 170, 90))
part(Vector3.new(60, 0.1, 8), CFrame.new(0, 0.05, 0), Color3.fromRGB(150, 150, 150))
for c = 0, 29 do -- the street takes its cells
	for r = 13, 16 do
		grid.taken[r * grid.cols + c] = "street"
	end
end

type House = { id: number, part: Part, wide: number, deep: number, x: number, z: number, turn: number }
local houses: { House } = {}
local function stand(h: House, x: number, z: number, turn: number, high: number)
	h.part.CFrame = CFrame.new(x, h.part.Size.Y / 2 + high, z) * CFrame.Angles(0, turn, 0)
end
for i, spot in { { -16, -16 }, { 0, -16 }, { 16, -16 } } do
	local h: House = { id = i, part = part(Vector3.new(8, 5, 6), CFrame.identity, Color3.fromHSV(i / 4, 0.5, 0.9)), wide = 8, deep = 6, x = spot[1], z = spot[2], turn = 0 }
	Grid.put(grid, i, h.x, h.z, h.turn, h.wide, h.deep)
	stand(h, h.x, h.z, h.turn, 0)
	houses[i] = h
end

local marks: { Part } = {}
local COLOURS = { free = Color3.fromRGB(60, 220, 90), taken = Color3.fromRGB(230, 60, 50), out = Color3.fromRGB(235, 235, 235) }
local function show(cells: { any })
	for i = #marks + 1, #cells do
		local mark = part(Vector3.new(CELL * 0.9, 0.1, CELL * 0.9), CFrame.identity, COLOURS.free)
		mark.CanCollide, mark.CanQuery, mark.Material = false, false, Enum.Material.Neon
		marks[i] = mark
	end
	for i, mark in marks do
		local cell = cells[i]
		mark.Transparency = if cell then (if cell.state == "out" then 0.7 else 0.35) else 1
		if cell then
			mark.Color, mark.CFrame = COLOURS[cell.state], CFrame.new(cell.x, 0.2, cell.z)
		end
	end
end

local lights: { Part } = {} -- one for each wall the house in the hand shares
local function light(walls: { Walls.Line })
	for i = #lights + 1, #walls do
		local bar = part(Vector3.one, CFrame.identity, Color3.fromRGB(255, 235, 120))
		bar.CanCollide, bar.CanQuery, bar.Material = false, false, Enum.Material.Neon
		lights[i] = bar
	end
	for i, bar in lights do
		local wall = walls[i]
		bar.Transparency = if wall then 0 else 1
		if wall then
			bar.Size, bar.CFrame = Vector3.new(0.3, 0.3, wall.long), CFrame.new(wall.x, 6.8, wall.z) * CFrame.Angles(0, wall.turn, 0)
		end
	end
end

local function ray(x: number, y: number): Ray
	return workspace.CurrentCamera:ScreenPointToRay(x, y)
end
local function ground(r: Ray): (number, number)
	local k = -r.Origin.Y / math.min(r.Direction.Y, -0.01)
	local p = r.Origin + r.Direction * k
	return p.X, p.Z
end

local held: House? = nil
local hold: Hold.Hold? = nil
local pointer: InputObject? = nil
local last = Vector2.zero
local snapped: { number }? = nil -- where it would stand: at a wall, beside the street, or where the hand is
local spot: Walls.Spot? = nil -- the wall it clicks to now

local function frame(dt: number)
	local h, state = held, hold
	if not (h and state) then
		return
	end
	Hold.step(state, dt)
	local x, z, turn = state.x, state.z, state.turn
	local others: { Walls.Piece } = {}
	for _, other in houses do
		if other ~= h then
			table.insert(others, other :: any)
		end
	end
	spot = if state.whirl then nil else Walls.click(others, x, z, turn, h.wide, h.deep, spot, function(sx, sz, st)
		return select(2, Grid.under(grid, sx, sz, st, h.wide, h.deep, h.id)) -- not in the street, nor off the land
	end)
	if spot then
		x, z, turn = spot.x, spot.z, spot.turn
	elseif not state.whirl then
		local sx, sz, st = Hold.along(x, z, h.deep, streets, 3)
		if sx and sz and st then
			x, z, turn = sx, sz, st
		end
	end
	light(if spot then Walls.shared(others, x, z, turn, h.wide, h.deep) else {})
	snapped = { x, z, turn }
	stand(h, x, z, turn, 1.5)
	show((Grid.under(grid, x, z, turn, h.wide, h.deep, h.id)))
end

local function drop()
	local h, at = held, snapped
	held, hold, snapped, spot = nil, nil, nil, nil
	show({})
	light({})
	if not h then
		return
	end
	if at and Grid.put(grid, h.id, at[1], at[2], at[3], h.wide, h.deep) then
		local x, z, turn = h.x, h.z, h.turn
		Undo.note(undo, function()
			Grid.put(grid, h.id, x, z, turn, h.wide, h.deep)
			h.x, h.z, h.turn = x, z, turn
			stand(h, x, z, turn, 0)
		end)
		h.x, h.z, h.turn = at[1], at[2], at[3]
	end
	stand(h, h.x, h.z, h.turn, 0) -- red or pale: back to where it was
end

local function tapTurn()
	if hold then
		Hold.tap(hold)
	end
end

UserInputService.InputBegan:Connect(function(input, used)
	if used then
		return
	end
	if input.KeyCode == Enum.KeyCode.T then
		tapTurn()
	elseif input.KeyCode == Enum.KeyCode.Z and not held then
		Undo.back(undo)
	end
	local press = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	if not press or pointer then
		return
	end
	pointer, last = input, Vector2.new(input.Position.X, input.Position.Y)
	local r = ray(input.Position.X, input.Position.Y)
	local hit = workspace:Raycast(r.Origin, r.Direction * 1000)
	for _, h in houses do
		if hit and hit.Instance == h.part then
			local fx, fz = ground(r)
			held, hold = h, Hold.new(h.x, h.z, h.turn, fx, fz)
		end
	end
end)
UserInputService.InputChanged:Connect(function(input: InputObject)
	local moved = Vector2.new(input.Position.X, input.Position.Y)
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		Orbit.zoom(orbit, 0.9 ^ input.Position.Z)
	elseif input.UserInputType == Enum.UserInputType.MouseMovement and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		Orbit.turn(orbit, -input.Delta.X * 0.006, input.Delta.Y * 0.004)
	elseif pointer and (input == pointer or (input.UserInputType == Enum.UserInputType.MouseMovement and pointer.UserInputType == Enum.UserInputType.MouseButton1)) then
		if hold then
			local fx, fz = ground(ray(moved.X, moved.Y))
			Hold.drag(hold, fx, fz, CELL)
		else
			Orbit.drag(orbit, moved.X - last.X, moved.Y - last.Y, workspace.CurrentCamera.ViewportSize.Y)
		end
		last = moved
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if pointer and input.UserInputType == pointer.UserInputType and (input == pointer or input.UserInputType == Enum.UserInputType.MouseButton1) then
		pointer = nil
		drop()
	end
end)

local screen = Instance.new("ScreenGui")
screen.ResetOnSpawn, screen.Parent = false, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local button = Instance.new("TextButton")
button.Size, button.Position, button.Text = UDim2.fromOffset(72, 72), UDim2.new(1, -90, 0.5, 0), "Turn"
button.Parent = screen
button.Activated:Connect(tapTurn) -- while one finger holds a house, another one taps this

local camera = workspace.CurrentCamera
RunService.RenderStepped:Connect(function(dt)
	camera.CameraType = Enum.CameraType.Scriptable
	local way = (if UserInputService:IsKeyDown(Enum.KeyCode.E) then 1 else 0) - (if UserInputService:IsKeyDown(Enum.KeyCode.Q) then 1 else 0)
	Orbit.turn(orbit, way * 1.6 * dt, 0)
	camera.CFrame = Orbit.cframe(orbit, dt)
	frame(dt)
end)
