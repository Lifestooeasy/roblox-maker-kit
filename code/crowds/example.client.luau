--!strict
-- example.client.luau: a small park with 120 people. A LocalScript in StarterPlayerScripts; the folder `src` lies beside it under the name "Crowds".
-- Tap somebody: the bubble. Hold somebody and pull: they hang on your finger until you let go. Tap the free ground: a new snack bar, and everybody cheers.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Crowd = require("./Crowds/Crowd")
local Walkers = require("./Crowds/Walkers")
local Bubble = require("./Crowds/Bubble")
local Ways = require("./Crowds/Ways")

local function block(name: string, size: Vector3, at: Vector3, colour: Color3): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.Position, part.Color, part.Anchored = name, size, at, colour, true
	part.Material, part.CanTouch, part.CanQuery = Enum.Material.SmoothPlastic, false, false
	part.Parent = workspace
	return part
end
-- the ways: any shape. A street with a bend, a path through the green, a round place
local ways = Ways.new()
ways:path({ { -60, 0 }, { 0, 0 }, { 40, 20 }, { 60, 60 } }, { kind = "pavement", wide = 5 })
ways:path({ { 0, 0 }, { -10, 35 }, { 15, 60 }, { 60, 60 } }, { kind = "path", wide = 3 })
local ring = {}
for i = 0, 12 do
	ring[i + 1] = { -10 + 20 * math.cos(i / 6 * math.pi), -30 + 20 * math.sin(i / 6 * math.pi) }
end
ways:path(ring, { kind = "path", wide = 3 })
ways:path({ { 0, 0 }, { -10, -10 } }, { kind = "path", wide = 3 })
for _, road in ways.roads do
	for _, edge in road do
		local a, b = ways.points[edge.a], ways.points[edge.b]
		local from, till = Vector3.new(a.x, 0, a.z), Vector3.new(b.x, 0, b.z)
		local slab = block("Way", Vector3.new(edge.wide or 3, 0.2, edge.long + 2), Vector3.zero, Color3.fromHex("E9DDB8"))
		slab.CFrame = CFrame.lookAt((from + till) / 2, till)
	end
end

local crowd = Crowd.new({ seed = 7, ways = ways, far = 70 })
local count = 0
-- a building with its middle at x, z, turned as you like; its door finds the nearest way by itself
local function build(name: string, x: number, z: number, turn: number, gives: { [string]: number }, more: { [string]: any }?): Crowd.Place
	count += 1
	local house = block(name, Vector3.new(8, 5, 6), Vector3.zero, Color3.fromHSV(count * 0.17 % 1, 0.6, 0.95))
	house.CFrame = CFrame.new(x, 2.5, z) * CFrame.Angles(0, turn, 0)
	local doorX, doorZ = Ways.door(x, z, turn, 6)
	local place: any = { id = count, name = name, x = doorX, z = doorZ, turn = turn, gives = gives, seats = 5, secs = 5, inside = true }
	for key, value in (more or {}) :: { [string]: any } do
		place[key] = value
	end
	crowd:place(place)
	crowd:celebrate(x, z, 30, place)
	return place
end
build("Snack Bar", -30, 9, 0, { food = 1 }, { price = 3, says = { "I love this donut!" } })
build("Big Slide", 52, 28, math.rad(60), { fun = 1 }, { price = 4 })
build("Flower Bed", 2, 40, 0, {}, { pretty = 8 })

local walkers = Walkers.new({ crowd = crowd, parent = workspace, most = Walkers.most(), floor = 0.1 })
local bubble = Bubble.new(Players.LocalPlayer:WaitForChild("PlayerGui"), { food = "\u{1F369}", fun = "\u{1F3A2}", rest = "\u{1FA91}" })
for _ = 1, math.min(120, walkers.most) do
	crowd:join()
end
RunService.RenderStepped:Connect(function(dt)
	crowd:step(dt)
	walkers:frame(dt, workspace.CurrentCamera)
	bubble:frame(walkers)
end)

local under: Crowd.Person?, from, input = nil, Vector3.zero, nil :: InputObject?
local function ray(at: Vector3): Ray
	return workspace.CurrentCamera:ScreenPointToRay(at.X, at.Y)
end
UserInputService.InputBegan:Connect(function(what, taken)
	if not taken and (what.UserInputType == Enum.UserInputType.Touch or what.UserInputType == Enum.UserInputType.MouseButton1) then
		input, from = what, what.Position
		under = walkers:hit(ray(from), walkers:finger(workspace.CurrentCamera, 22))
	end
end)
UserInputService.InputChanged:Connect(function(what: InputObject)
	if under and (what == input or what.UserInputType == Enum.UserInputType.MouseMovement) and (what.Position - from).Magnitude > 10 then
		if under.doing ~= "held" then
			crowd:lift(under)
			bubble:show(under)
		end
		local at = Walkers.ground(ray(what.Position), 2)
		if at then
			crowd:carry(under, at.X, at.Z)
		end
	end
end)
UserInputService.InputEnded:Connect(function(what)
	if input ~= what then
		return
	end
	if under and under.doing == "held" then
		crowd:drop(under)
	elseif under then
		bubble:show(under)
	else
		bubble:show(nil)
		local at = Walkers.ground(ray(what.Position), 0)
		if at and at.Magnitude < 200 then
			build("Snack Bar", at.X, at.Z, math.random() * 6.28, { food = 1 }, { price = 3 })
		end
	end
	under, input = nil, nil
end)
