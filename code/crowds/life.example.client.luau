--!strict
-- life.example.client.luau: a street with two benches and a house. A LocalScript in StarterPlayerScripts of the starter place; the folder `src` lies beside it under the name "Crowds".
-- People walk, sit down on the benches and on the flat roof, think in little bubbles, and notice things: tap the ground and they come to look; press F and they flee.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Crowd = require("./Crowds/Crowd")
local Walkers = require("./Crowds/Walkers")
local Ways = require("./Crowds/Ways")
local Seats = require("./Crowds/Seats")
local Thoughts = require("./Crowds/Thoughts")

-- A box as a part, and as 2 triangles (its top) for Seats. A real game measures the triangles of its meshes instead.
local function block(size: Vector3, at: Vector3, colour: Color3, tops: { any }?)
	local part = Instance.new("Part")
	part.Anchored, part.Size, part.Position, part.Color = true, size, at, colour
	part.Parent = workspace
	if tops then
		local y, x, z = at.Y + size.Y / 2, size.X / 2, size.Z / 2
		local a, b = Vector3.new(at.X - x, y, at.Z - z), Vector3.new(at.X + x, y, at.Z - z)
		local c, d = Vector3.new(at.X + x, y, at.Z + z), Vector3.new(at.X - x, y, at.Z + z)
		table.insert(tops, { a = a, b = b, c = c })
		table.insert(tops, { a = a, b = c, c = d })
	end
end

local ways = Ways.new()
ways:path({ { -40, 0 }, { 40, 0 } }, { kind = "pavement", wide = 5 })
block(Vector3.new(100, 1, 60), Vector3.new(0, -0.5, 0), Color3.fromRGB(110, 170, 90))
block(Vector3.new(84, 0.1, 6), Vector3.new(0, 0.05, 0), Color3.fromRGB(190, 190, 190))

local seats = {}
local function furniture(size: Vector3, at: Vector3, colour: Color3, options: any)
	local tops = {}
	block(size, at, colour, tops)
	for _, seat in Seats.find(tops, options) do
		table.insert(seats, { x = seat.x, y = seat.y, z = seat.z, free = 0 }) -- free: from when somebody may sit here again
	end
end
furniture(Vector3.new(5, 1.2, 1.6), Vector3.new(-14, 0.6, 6), Color3.fromRGB(150, 100, 60), { most = 3 })
furniture(Vector3.new(5, 1.2, 1.6), Vector3.new(14, 0.6, 6), Color3.fromRGB(150, 100, 60), { most = 3 })
furniture(Vector3.new(14, 7, 9), Vector3.new(0, 3.5, 12), Color3.fromRGB(230, 200, 150), { most = 3, apart = 3 })

local crowd = Crowd.new({ seed = 3, ways = ways, wants = { food = 70, fun = 50 } })
local x, z = Ways.door(-28, -8, math.pi, 6)
block(Vector3.new(7, 5, 6), Vector3.new(-28, 2.5, -8), Color3.fromRGB(220, 120, 110))
crowd:place({ id = "snacks", name = "Snack Bar", x = x, z = z, gives = { food = 1 }, inside = true, seats = 3, price = 2 })
for _ = 1, 40 do
	crowd:join()
end

local walkers = Walkers.new({ crowd = crowd, parent = workspace, most = Walkers.most(), simple = 90 })
local thoughts = Thoughts.new({ crowd = crowd, walkers = walkers, parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
local wait = 0
RunService.RenderStepped:Connect(function(dt)
	crowd:step(dt)
	wait -= dt
	if wait <= 0 then -- now and then somebody near a free seat takes it
		wait = 1.5
		for _, seat in seats do
			if crowd.now < seat.free then
				continue
			end
			for _, p in crowd.people do
				local px, pz = Crowd.where(p, crowd.now)
				if p.doing == "walk" and (px - seat.x) ^ 2 + (pz - seat.z) ^ 2 < 15 ^ 2 then
					local long = 8 + (p.id % 5) * 2
					crowd:sit(p, seat.x, seat.z, seat.y, long, math.pi) -- on to the roof they hop without stairs
					seat.free = crowd.now + long + 2
					break
				end
			end
		end
	end
	walkers:frame(dt, workspace.CurrentCamera)
	thoughts:frame(workspace.CurrentCamera.CFrame.Position)
end)

UserInputService.InputEnded:Connect(function(input, used)
	if used then
		return
	end
	local mouse = UserInputService:GetMouseLocation()
	local ray = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
	local at = Walkers.ground(ray, 0)
	if not at then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		crowd:react(at.X, at.Z, 25, "come", "new")
	elseif input.KeyCode == Enum.KeyCode.F then
		crowd:react(at.X, at.Z, 25, "flee")
	end
end)
